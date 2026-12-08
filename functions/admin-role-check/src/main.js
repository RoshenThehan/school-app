import { Client, Account, Users, TablesDB, Query, ID } from 'node-appwrite';
import { randomBytes, scryptSync } from 'node:crypto';

const DB = '6ae336b50039657eefeb';
const STUDENTS = '6ae33768001d98110fb2';
const MARKS = '6ae3377f003d27941937';
const ADMINS = '6ae3374c001264511388';
const ATTENDANCE = 'attendance';

export default async ({ req, res, error }) => {
  const reply = (body, status = 200) => res.json(body, status);
  try {
    const headers = req.headers || {};
    const jwt = headers['x-appwrite-user-jwt'] || headers['X-Appwrite-User-JWT'];
    const endpoint = process.env.APPWRITE_FUNCTION_API_ENDPOINT;
    const projectId = process.env.APPWRITE_FUNCTION_PROJECT_ID;
    const apiKey = headers['x-appwrite-key'];
    if (!jwt) return reply({ success: false, message: 'Sign in required.' }, 401);
    if (!endpoint || !projectId || !apiKey) return reply({ success: false, message: 'Server configuration error.' }, 500);

    const userClient = new Client().setEndpoint(endpoint).setProject(projectId).setJWT(jwt);
    const user = await new Account(userClient).get();
    const adminClient = new Client().setEndpoint(endpoint).setProject(projectId).setKey(apiKey);
    const tables = new TablesDB(adminClient);
    const adminRows = await tables.listRows({
      databaseId: DB, tableId: ADMINS,
      queries: [Query.equal('Email', user.email.toLowerCase()), Query.equal('Role', 'admin'), Query.limit(1)]
    });
    const adminRow = adminRows.rows?.[0];
    const adminData = adminRow?.data || adminRow;
    if (!adminData || adminData.IsActive === false) {
      return reply({ success: false, authorized: false, message: 'Administrator access denied.' }, 403);
    }

    // Empty body preserves the existing admin login verification contract.
    const input = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
    const action = String(input.action || 'verify');
    if (action === 'verify') return reply({ success: true, authorized: true, email: user.email });

    const list = async (tableId, queries = []) => {
      const result = await tables.listRows({
        databaseId: DB,
        tableId,
        ttl: 0,
        // Show the newest records first so newly entered results are visible.
        queries: [...queries, Query.orderDesc('$createdAt'), Query.limit(100)],
        // Never serve a cached list after an administrator adds or updates records.
        ttl: 0
      });
      return (result.rows || []).map(row => ({ $id: row.$id, ...(row.data || row) }));
    };
    const clean = (source, allowed) => Object.fromEntries(allowed.filter(k => source[k] !== undefined).map(k => [k, source[k]]));
    const makePinHash = (pin) => {
      if (!/^\d{6,12}$/.test(String(pin))) throw new Error('PIN must contain 6 to 12 digits.');
      const n = 16384, r = 8, p = 1;
      const salt = randomBytes(16);
      const hash = scryptSync(String(pin), salt, 64, { N:n, r, p });
      return `scrypt$${n}$${r}$${p}$${salt.toString('base64url')}$${hash.toString('base64url')}`;
    };
    const rowId = String(input.rowId || '');

    switch (action) {
      case 'dashboard': {
        const [students, marks, attendance] = await Promise.all([
          tables.listRows({ databaseId: DB, tableId: STUDENTS, queries: [Query.limit(1)] }),
          tables.listRows({ databaseId: DB, tableId: MARKS, queries: [Query.limit(1)] }),
          tables.listRows({ databaseId: DB, tableId: ATTENDANCE, queries: [Query.limit(1)] })
        ]);
        return reply({ success: true, counts: { students: students.total || 0, marks: marks.total || 0, attendance: attendance.total || 0 } });
      }
      case 'students.list':
        return reply({ success: true, rows: await list(STUDENTS, input.search ? [Query.search('studentName', String(input.search))] : []) });
      case 'students.create': {
        const data = clean(input.data || {}, ['StudentId','studentName','parentUid','Class','Section','AcademicYear','IsActive','PinHash']);
        if (!data.StudentId || !data.studentName || !data.parentUid) return reply({ success:false, message:'Admission number, student name and parent UID are required.' }, 400);
        data.IsActive = data.IsActive !== false;
        if (input.data?.Pin) data.PinHash = makePinHash(input.data.Pin);
        delete data.Pin;
        const row = await tables.createRow({ databaseId: DB, tableId: STUDENTS, rowId: ID.unique(), data });
        return reply({ success:true, row: { $id: row.$id, ...(row.data || row) } }, 201);
      }
      case 'students.update': {
        if (!rowId) return reply({ success:false, message:'Student row ID is required.' }, 400);
        const data = clean(input.data || {}, ['studentName','parentUid','Class','Section','AcademicYear','IsActive','PinHash']);
        if (input.data?.Pin) data.PinHash = makePinHash(input.data.Pin);
        delete data.Pin;
        const row = await tables.updateRow({ databaseId: DB, tableId: STUDENTS, rowId, data });
        return reply({ success:true, row: { $id: row.$id, ...(row.data || row) } });
      }
      case 'marks.list':
        return reply({ success:true, rows: await list(MARKS) });
      case 'marks.create': {
        const data = clean(input.data || {}, ['StudentId','Subject','Score','TeacherId','ExamName','AcademicYear','Term','Grade','Class','IsPublished']);
        if (!data.StudentId || !data.Subject || !Number.isInteger(Number(data.Score)) || Number(data.Score) < 0 || Number(data.Score) > 100) return reply({ success:false, message:'Student, subject and a score from 0 to 100 are required.' }, 400);
        data.Score = Number(data.Score);
        data.TeacherId = user.email;
        data.IsPublished = data.IsPublished === true;
        const row = await tables.createRow({ databaseId: DB, tableId: MARKS, rowId: ID.unique(), data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'marks.update': {
        if (!rowId) return reply({ success:false, message:'Result row ID is required.' }, 400);
        const data = clean(input.data || {}, ['Subject','Score','ExamName','AcademicYear','Term','Grade','Class','IsPublished']);
        if (data.Score !== undefined) {
          data.Score = Number(data.Score);
          if (!Number.isInteger(data.Score) || data.Score < 0 || data.Score > 100) return reply({ success:false, message:'Score must be between 0 and 100.' }, 400);
        }
        const row = await tables.updateRow({ databaseId: DB, tableId: MARKS, rowId, data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } });
      }
      case 'attendance.list':
        return reply({ success:true, rows: await list(ATTENDANCE) });
      case 'attendance.mark': {
        const data = clean(input.data || {}, ['StudentId','AttendanceDate','Status','Class','Section','AcademicYear','Remarks']);
        if (!data.StudentId || !data.AttendanceDate || !['Present','Absent','Late','Leave'].includes(data.Status)) return reply({ success:false, message:'Student, date and valid attendance status are required.' }, 400);
        data.MarkedBy = user.email;
        const row = await tables.createRow({ databaseId: DB, tableId: ATTENDANCE, rowId: ID.unique(), data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'attendance.update': {
        if (!rowId) return reply({ success:false, message:'Attendance row ID is required.' }, 400);
        const data = clean(input.data || {}, ['Status','Remarks']);
        const row = await tables.updateRow({ databaseId: DB, tableId: ATTENDANCE, rowId, data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } });
      }
      case 'admins.list':
        return reply({ success:true, rows: await list(ADMINS) });
      case 'admins.add': {
        const email = String(input.email || '').trim().toLowerCase();
        if (!email || !email.includes('@')) return reply({ success:false, message:'Enter a valid administrator email.' }, 400);
        const users = new Users(adminClient);
        const found = await users.list({ queries:[Query.equal('email', email), Query.limit(1)] });
        if (!found.users?.length) return reply({ success:false, message:'Create this person’s Appwrite Auth account first, then add the administrator role.' }, 404);
        const existing = await tables.listRows({ databaseId:DB, tableId:ADMINS, queries:[Query.equal('Email',email),Query.limit(1)] });
        if (existing.rows?.length) return reply({ success:false, message:'This email already has an administrator record.' }, 409);
        const row = await tables.createRow({ databaseId:DB, tableId:ADMINS, rowId:ID.unique(), data:{Email:email,Role:'admin',IsActive:true} });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'admins.setActive': {
        if (!rowId) return reply({ success:false, message:'Administrator row ID is required.' }, 400);
        if (rowId === adminRow.$id && input.isActive !== true) return reply({ success:false, message:'You cannot deactivate your own administrator account.' }, 400);
        const row = await tables.updateRow({ databaseId:DB, tableId:ADMINS, rowId, data:{IsActive:input.isActive === true} });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } });
      }
      default:
        return reply({ success:false, message:'Unknown action.' }, 400);
    }
  } catch (e) {
    error(`School admin API failed: ${e?.stack || e}`);
    const message = String(e?.message || 'Request failed');
    return reply({ success:false, message: message.includes('unique') ? 'A record already exists for this student and date.' : 'The request could not be completed. Check the data and try again.' }, 500);
  }
};
