import { Client, Account, Users, TablesDB, Query, ID } from 'node-appwrite';
import { randomBytes, scryptSync } from 'node:crypto';

const DB = '6ae336b50039657eefeb';
const STUDENTS = '6ae33768001d98110fb2';
const MARKS = '6ae3377f003d27941937';
const ADMINS = '6ae3374c001264511388';
const TEACHERS = 'teachers';
const ASSIGNMENTS = 'teacher_assignments';
const ATTENDANCE = 'attendance';

export default async ({ req, res, error }) => {
  const reply = (body, status = 200) => res.json(body, status);
  try {
    if (req.method && req.method !== 'POST') return reply({ success: false, message: 'Method not allowed.' }, 405);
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
    // Parse the request before role checks so the same endpoint can safely serve both portals.
    const rawBody = typeof req.body === 'string' ? req.body : JSON.stringify(req.body || {});
    if (rawBody.length > 16384) return reply({ success: false, message: 'Request is too large.' }, 413);
    let input;
    try {
      input = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
    } catch {
      return reply({ success: false, message: 'Invalid JSON request.' }, 400);
    }
    if (!input || typeof input !== 'object' || Array.isArray(input)) {
      return reply({ success: false, message: 'Invalid request body.' }, 400);
    }
    if (input.data !== undefined && (!input.data || typeof input.data !== 'object' || Array.isArray(input.data))) {
      return reply({ success: false, message: 'Invalid record data.' }, 400);
    }
    const action = String(input.action || 'verify');
    if (action.length > 64) return reply({ success: false, message: 'Invalid action.' }, 400);
    const email = user.email.toLowerCase();
    const [adminRows, teacherRows, parentRows] = await Promise.all([
      tables.listRows({ databaseId: DB, tableId: ADMINS, queries: [Query.equal('Email', email), Query.equal('Role', 'admin'), Query.limit(1)] }),
      tables.listRows({ databaseId: DB, tableId: TEACHERS, queries: [Query.equal('Email', email), Query.limit(1)] }),
      tables.listRows({ databaseId: DB, tableId: STUDENTS, ttl: 0, queries: [Query.equal('parentUid', user.$id), Query.limit(100)] })
    ]);
    const adminRow = adminRows.rows?.[0];
    const adminData = adminRow?.data || adminRow;
    const teacherRow = teacherRows.rows?.[0];
    const teacherData = teacherRow?.data || teacherRow;
    const isAdmin = !!adminData && adminData.IsActive !== false;
    const isTeacher = !!teacherData && teacherData.IsActive !== false && teacherData.UserId === user.$id;
    const parentChildren = (parentRows.rows || [])
      .map(row => ({ $id: row.$id, ...(row.data || row) }))
      .filter(row => row.IsActive !== false && String(row.parentUid || '') === user.$id);
    const isParent = parentChildren.length > 0;
    const role = isAdmin ? 'admin' : (isTeacher ? 'teacher' : (isParent ? 'parent' : null));
    if (!role) return reply({ success: false, authorized: false, message: 'This account has no active school portal access.' }, 403);

    if (action === 'nova.chat') {
      if (role === 'parent') return reply({ success: false, message: 'NOVA staff access is not available in the parent portal.' }, 403);
      const backendUrl = process.env.NOVA_BACKEND_URL;
      const backendKey = process.env.NOVA_BACKEND_KEY;
      if (!backendUrl || !backendKey) {
        return reply({ success: false, message: 'NOVA AI service is not configured yet.' }, 503);
      }
      const message = String(input.message || '').trim();
      const history = Array.isArray(input.history)
        ? input.history.filter(item => item && ['user', 'assistant'].includes(item.role) && typeof item.content === 'string').slice(-8)
        : [];
      if (!message || message.length > 4000) {
        return reply({ success: false, message: 'Enter a message of up to 4,000 characters.' }, 400);
      }

      // Build trusted school context only from the authenticated Appwrite identity
      // and role-scoped records. Never send student marks, PIN hashes or private rows
      // to the general-purpose model.
      let assignments = [];
      if (role === 'teacher') {
        const assignedRows = await tables.listRows({
          databaseId: DB,
          tableId: ASSIGNMENTS,
          ttl: 0,
          queries: [
            Query.equal('TeacherEmail', email),
            Query.equal('IsActive', true),
            Query.limit(100)
          ]
        });
        assignments = (assignedRows.rows || []).map(row => {
          const data = row.data || row;
          return {
            className: String(data.Class || ''),
            section: String(data.Section || ''),
            subject: String(data.Subject || '')
          };
        }).filter(item => item.className && item.section && item.subject);
      }

      const schoolContext = [
        'Trusted school context for this conversation:',
        'School: Bandagiriya National School, Sri Lanka.',
        'Authenticated staff member: ' + String(teacherData?.Name || user.name || 'School staff'),
        'Verified role: ' + role,
        role === 'teacher'
          ? 'Verified active teaching assignments: ' + (assignments.length
              ? assignments.map(a => a.className + '-' + a.section + ' (' + a.subject + ')').join('; ')
              : 'No active assignments are currently recorded.')
          : 'The authenticated user has an active administrator role.',
        'The connected database currently contains student, marks, attendance, teacher and teacher-assignment records.',
        'Announcements and timetable data are not currently connected to NOVA.',
        'Use this context as factual information. Do not invent school policies, dates, announcements, timetables, student records or results.',
        'Do not reveal private student information. If a question needs data not included here, explain that the relevant school data is not yet connected.'
      ].join('\\n');

      try {
        const upstream = await fetch(new URL('/v1/chat', backendUrl), {
          method: 'POST',
          headers: {
            'X-NOVA-Key': backendKey,
            'Content-Type': 'application/json'
          },
          body: JSON.stringify({
            actorId: user.$id,
            message: schoolContext + '\\n\\nStaff question: ' + message,
            history
          }),
          signal: AbortSignal.timeout(110000)
        });
        const payload = await upstream.json().catch(() => ({}));
        if (!upstream.ok || payload.success !== true || typeof payload.answer !== 'string') {
          error(`NOVA backend returned HTTP ${upstream.status}`);
          return reply({ success: false, message: payload.detail || payload.message || 'NOVA is temporarily unavailable.' }, 502);
        }
        return reply({ success: true, answer: payload.answer });
      } catch (novaError) {
        error(`NOVA upstream request failed: ${novaError}`);
        return reply({ success: false, message: 'NOVA could not reach its AI engine. Please try again.' }, 502);
      }
    }
    if (action === 'verify') return reply({ success: true, authorized: true, role, email: user.email, name: teacherData?.Name || user.name });
    if (role === 'parent') {
      const children = parentChildren.map(row => ({
        StudentId: String(row.StudentId || ''),
        studentName: String(row.studentName || ''),
        Class: String(row.Class || ''),
        Section: String(row.Section || ''),
        AcademicYear: row.AcademicYear ?? null
      }));
      if (action === 'parent.verify' || action === 'verify') {
        return reply({ success: true, authorized: true, role: 'parent', name: user.name, children });
      }
      if (action === 'parent.children.list') return reply({ success: true, rows: children });
      if (action === 'parent.marks.list' || action === 'parent.attendance.list') {
        const requestedId = String(input.studentId || '');
        const owned = parentChildren.find(row => String(row.StudentId || '') === requestedId);
        if (!owned) return reply({ success: false, message: 'You are not authorized to view this student.' }, 403);
        const tableId = action === 'parent.marks.list' ? MARKS : ATTENDANCE;
        const queries = [Query.equal('StudentId', requestedId), Query.limit(100)];
        if (action === 'parent.marks.list') queries.push(Query.equal('IsPublished', true));
        const result = await tables.listRows({ databaseId: DB, tableId, ttl: 0, queries });
        const allowed = action === 'parent.marks.list'
          ? ['StudentId','Subject','Score','ExamName','AcademicYear','Term','Grade','Class']
          : ['StudentId','AttendanceDate','Status','Class','Section','AcademicYear','Remarks'];
        const rows = (result.rows || []).map(row => {
          const data = row.data || row;
          return { $id: row.$id, ...Object.fromEntries(allowed.filter(key => data[key] !== undefined).map(key => [key, data[key]])) };
        });
        return reply({ success: true, rows });
      }
      return reply({ success: false, message: 'This action is not available to parent accounts.' }, 403);
    }
    const teacherAction = action.startsWith('teacher.');
    if ((role === 'admin' && teacherAction) || (role === 'teacher' && !teacherAction)) {
      return reply({ success: false, message: 'You are not allowed to perform this action.' }, 403);
    }
    if (action === 'verify') return reply({ success: true, authorized: true, email: user.email });

    const list = async (tableId, queries = []) => {
      const result = await tables.listRows({
        databaseId: DB,
        tableId,
        // Show the newest records first and avoid stale cached lists.
        ttl: 0,
        queries: [...queries, Query.orderDesc('$createdAt'), Query.limit(100)]
      });
      return (result.rows || []).map(row => ({ $id: row.$id, ...(row.data || row) }));
    };
    const clean = (source, allowed) => Object.fromEntries(allowed.filter(k => source[k] !== undefined).map(k => [k, source[k]]));
    // Never return credential material (including PIN hashes) to any portal.
    const publicStudent = (row, includeParentUid = false) => {
      const source = row.data || row;
      const fields = ['StudentId', 'studentName', 'Class', 'Section', 'AcademicYear', 'IsActive'];
      if (includeParentUid) fields.push('parentUid');
      return { $id: row.$id, ...clean(source, fields) };
    };
    const makePinHash = (pin) => {
      if (!/^\d{6,12}$/.test(String(pin))) throw new Error('PIN must contain 6 to 12 digits.');
      const n = 16384, r = 8, p = 1;
      const salt = randomBytes(16);
      const hash = scryptSync(String(pin), salt, 64, { N:n, r, p });
      return `scrypt$${n}$${r}$${p}$${salt.toString('base64url')}$${hash.toString('base64url')}`;
    };
    const rowId = String(input.rowId || '');
    const teacherAssignments = async (teacherEmail = email) => {
      const result = await tables.listRows({ databaseId: DB, tableId: ASSIGNMENTS, ttl: 0,
        queries: [Query.equal('TeacherEmail', teacherEmail), Query.equal('IsActive', true), Query.limit(100)] });
      return (result.rows || []).map(row => ({ $id: row.$id, ...(row.data || row) }));
    };
    const assertAssignment = async (className, section, subject) => {
      const assigned = await teacherAssignments();
      const match = assigned.find(a => a.Class === String(className) &&
        a.Section === String(section) && (!subject || a.Subject.toLowerCase() === String(subject).toLowerCase()));
      if (!match) throw new Error('This class, section or subject is not assigned to your account.');
      return match;
    };
    const findAssignedStudent = async (studentId, className, section) => {
      const found = await tables.listRows({ databaseId: DB, tableId: STUDENTS, ttl: 0,
        queries: [Query.equal('StudentId', String(studentId)), Query.equal('Class', String(className)),
          Query.equal('Section', String(section)), Query.limit(1)] });
      const row = found.rows?.[0];
      return row ? { $id: row.$id, ...(row.data || row) } : null;
    };

    switch (action) {
      case 'dashboard': {
        const [students, marks, attendance] = await Promise.all([
          tables.listRows({ databaseId: DB, tableId: STUDENTS, queries: [Query.limit(1)] }),
          tables.listRows({ databaseId: DB, tableId: MARKS, queries: [Query.limit(1)] }),
          tables.listRows({ databaseId: DB, tableId: ATTENDANCE, queries: [Query.limit(1)] })
        ]);
        return reply({ success: true, counts: { students: students.total || 0, marks: marks.total || 0, attendance: attendance.total || 0 } });
      }
      case 'students.list': {
        const rows = await list(STUDENTS, input.search ? [Query.search('studentName', String(input.search).trim().slice(0, 100))] : []);
        return reply({ success: true, rows: rows.map(row => publicStudent(row, true)) });
      }
      case 'students.create': {
        const data = clean(input.data || {}, ['StudentId','studentName','parentUid','Class','Section','AcademicYear','IsActive']);
        data.StudentId = String(data.StudentId || '').trim();
        data.studentName = String(data.studentName || '').trim();
        data.parentUid = String(data.parentUid || '').trim();
        if (!/^[A-Za-z0-9-]{3,32}$/.test(data.StudentId) || !data.studentName || data.studentName.length > 100 || !data.parentUid || data.parentUid.length > 50) {
          return reply({ success:false, message:'Enter a valid admission number, student name (up to 100 characters) and parent UID.' }, 400);
        }
        data.IsActive = data.IsActive !== false;
        if (input.data?.Pin) data.PinHash = makePinHash(input.data.Pin);
        delete data.Pin;
        const row = await tables.createRow({ databaseId: DB, tableId: STUDENTS, rowId: ID.unique(), data });
        return reply({ success:true, row: publicStudent(row, true) }, 201);
      }
      case 'students.update': {
        if (!rowId) return reply({ success:false, message:'Student row ID is required.' }, 400);
        const data = clean(input.data || {}, ['studentName','parentUid','Class','Section','AcademicYear','IsActive']);
        if (data.studentName !== undefined) data.studentName = String(data.studentName).trim();
        if (data.parentUid !== undefined) data.parentUid = String(data.parentUid).trim();
        if (data.studentName !== undefined && (!data.studentName || data.studentName.length > 100)) return reply({ success:false, message:'Student name must contain 1 to 100 characters.' }, 400);
        if (data.parentUid !== undefined && (!data.parentUid || data.parentUid.length > 50)) return reply({ success:false, message:'Parent UID must contain 1 to 50 characters.' }, 400);
        if (data.Class !== undefined && String(data.Class).length > 20) return reply({ success:false, message:'Class is too long.' }, 400);
        if (data.Section !== undefined && String(data.Section).length > 20) return reply({ success:false, message:'Section is too long.' }, 400);
        if (data.AcademicYear !== undefined && (!Number.isInteger(Number(data.AcademicYear)) || Number(data.AcademicYear) < 2020 || Number(data.AcademicYear) > 2100)) return reply({ success:false, message:'Academic year must be between 2020 and 2100.' }, 400);
        if (data.IsActive !== undefined && typeof data.IsActive !== 'boolean') return reply({ success:false, message:'Invalid student status.' }, 400);
        if (input.data?.Pin) data.PinHash = makePinHash(input.data.Pin);
        delete data.Pin;
        const row = await tables.updateRow({ databaseId: DB, tableId: STUDENTS, rowId, data });
        return reply({ success:true, row: publicStudent(row, true) });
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
      case 'teachers.list':
        return reply({ success:true, rows: await list(TEACHERS) });
      case 'teachers.create': {
        const data = input.data || {};
        const name = String(data.Name || '').trim();
        const teacherEmail = String(data.Email || '').trim().toLowerCase();
        const password = String(data.Password || '');
        if (!name || name.length > 128 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(teacherEmail) || teacherEmail.length > 256 || password.length < 8 || password.length > 128) {
          return reply({ success:false, message:'Enter the teacher name, a valid email and a temporary password of at least 8 characters.' }, 400);
        }
        const users = new Users(adminClient);
        const existing = await users.list({ queries:[Query.equal('email', teacherEmail), Query.limit(1)] });
        if (existing.users?.length) return reply({ success:false, message:'An Appwrite account already exists for this email.' }, 409);
        const authUser = await users.create({ userId:ID.unique(), email:teacherEmail, password, name });
        try {
          const row = await tables.createRow({ databaseId:DB, tableId:TEACHERS, rowId:ID.unique(),
            data:{ UserId:authUser.$id, Email:teacherEmail, Name:name, IsActive:true } });
          const assignments = Array.isArray(data.Assignments) ? data.Assignments : [];
          if (assignments.length > 50) throw new Error('A teacher can have at most 50 assignments in one request.');
          const created = [];
          for (const a of assignments) {
            if (!a.Class || !a.Section || !a.Subject) continue;
            const assignment = await tables.createRow({ databaseId:DB, tableId:ASSIGNMENTS, rowId:ID.unique(),
              data:{ TeacherEmail:teacherEmail, Class:String(a.Class), Section:String(a.Section), Subject:String(a.Subject), IsActive:true } });
            created.push({ $id:assignment.$id, ...(assignment.data || assignment) });
          }
          return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) }, assignments:created }, 201);
        } catch (e) {
          try { await users.delete({ userId:authUser.$id }); } catch (_) {}
          throw e;
        }
      }
      case 'teachers.setActive': {
        if (!rowId) return reply({ success:false, message:'Teacher row ID is required.' }, 400);
        const row = await tables.updateRow({ databaseId:DB, tableId:TEACHERS, rowId, data:{ IsActive:input.isActive === true } });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } });
      }
      case 'assignments.list':
        return reply({ success:true, rows:await list(ASSIGNMENTS) });
      case 'assignments.create': {
        const d = input.data || {};
        const teacherEmail = String(d.TeacherEmail || '').trim().toLowerCase();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(teacherEmail) || teacherEmail.length > 256 || !d.Class || String(d.Class).length > 20 || !d.Section || String(d.Section).length > 20 || !d.Subject || String(d.Subject).length > 100) return reply({ success:false, message:'Enter a valid teacher email, class, section and subject.' }, 400);
        const teacher = await tables.listRows({ databaseId:DB, tableId:TEACHERS, queries:[Query.equal('Email',teacherEmail),Query.equal('IsActive',true),Query.limit(1)] });
        if (!teacher.rows?.length) return reply({ success:false, message:'Select an active teacher account.' }, 404);
        const row = await tables.createRow({ databaseId:DB, tableId:ASSIGNMENTS, rowId:ID.unique(),
          data:{ TeacherEmail:teacherEmail, Class:String(d.Class), Section:String(d.Section), Subject:String(d.Subject), IsActive:true } });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'assignments.setActive': {
        if (!rowId) return reply({ success:false, message:'Assignment row ID is required.' }, 400);
        const row = await tables.updateRow({ databaseId:DB, tableId:ASSIGNMENTS, rowId, data:{ IsActive:input.isActive === true } });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } });
      }
      case 'teacher.assignments.list':
        return reply({ success:true, rows:await teacherAssignments() });
      case 'teacher.students.list': {
        const assigned = await teacherAssignments();
        const all = new Map();
        for (const a of assigned) {
          const result = await tables.listRows({ databaseId:DB, tableId:STUDENTS, ttl:0,
            queries:[Query.equal('Class',a.Class),Query.equal('Section',a.Section),Query.equal('IsActive',true),Query.limit(100)] });
          for (const row of result.rows || []) all.set(row.$id, { $id:row.$id, ...(row.data || row) });
        }
        return reply({ success:true, rows:[...all.values()].map(row => publicStudent(row)) });
      }
      case 'teacher.marks.list': {
        const assigned = await teacherAssignments();
        const all = new Map();
        for (const a of assigned) {
          const result = await tables.listRows({ databaseId:DB, tableId:MARKS, ttl:0,
            queries:[Query.equal('Class',a.Class),Query.equal('Section',a.Section),Query.equal('Subject',a.Subject),Query.limit(100)] });
          for (const row of result.rows || []) all.set(row.$id, { $id:row.$id, ...(row.data || row) });
        }
        return reply({ success:true, rows:[...all.values()] });
      }
      case 'teacher.marks.create': {
        const d = input.data || {};
        await assertAssignment(d.Class, d.Section, d.Subject);
        const student = await findAssignedStudent(d.StudentId, d.Class, d.Section);
        if (!student) return reply({ success:false, message:'The student does not belong to your assigned class and section.' }, 403);
        const score = Number(d.Score);
        if (d.Score === undefined || d.Score === null || String(d.Score).trim() === '' || !Number.isInteger(score) || score < 0 || score > 100 || !d.Subject) return reply({ success:false, message:'Enter a subject and a score from 0 to 100.' }, 400);
        const data = clean(d,['StudentId','Subject','Score','ExamName','AcademicYear','Term','Grade','Class']);
        data.Score = score; data.TeacherId = email; data.IsPublished = false;
        const row = await tables.createRow({ databaseId:DB, tableId:MARKS, rowId:ID.unique(), data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'teacher.attendance.mark': {
        const d = input.data || {};
        await assertAssignment(d.Class, d.Section);
        const student = await findAssignedStudent(d.StudentId, d.Class, d.Section);
        if (!student) return reply({ success:false, message:'The student does not belong to your assigned class and section.' }, 403);
        if (!d.AttendanceDate || !['Present','Absent','Late','Leave'].includes(d.Status)) return reply({ success:false, message:'Enter a date and valid attendance status.' }, 400);
        const data = clean(d,['StudentId','AttendanceDate','Status','Class','Section','AcademicYear','Remarks']);
        data.MarkedBy = email;
        const row = await tables.createRow({ databaseId:DB, tableId:ATTENDANCE, rowId:ID.unique(), data });
        return reply({ success:true, row:{ $id:row.$id, ...(row.data || row) } }, 201);
      }
      case 'admins.list':
        return reply({ success:true, rows: await list(ADMINS) });
      case 'admins.add': {
        const email = String(input.email || '').trim().toLowerCase();
        if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || email.length > 256) return reply({ success:false, message:'Enter a valid administrator email.' }, 400);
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
    error(`School admin API request failed (${String(e?.name || 'Error')}).`);
    const message = String(e?.message || 'Request failed');
    return reply({ success:false, message: message.includes('unique') ? 'A record already exists for this student and date.' : 'The request could not be completed. Check the data and try again.' }, 500);
  }
};
