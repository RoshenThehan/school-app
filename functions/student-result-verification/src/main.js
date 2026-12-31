import { createHash, randomUUID, scrypt, timingSafeEqual } from "node:crypto";

export default async ({ req, res, log, error }) => {
  const DB = "6ae336b50039657eefeb";
  const STUDENTS = "6ae33768001d98110fb2";
  const MARKS = "6ae3377f003d27941937";
  const ATTENDANCE = "attendance";
  const ATTEMPTS = "login_attempts";
  const endpoint = process.env.APPWRITE_FUNCTION_API_ENDPOINT;
  const project = process.env.APPWRITE_FUNCTION_PROJECT_ID;
  const key = req.headers?.["x-appwrite-key"] || "";
  const reply = (status, body) => res.json(body, status);

  try {
    if (req.method !== "POST") return reply(405, { message: "Method not allowed" });
    const input = typeof req.body === "string" ? JSON.parse(req.body || "{}") : (req.body || {});
    const admission = String(input.admissionNumber || "").trim();
    const pin = String(input.pin || "");
    if (!/^[A-Za-z0-9-]{3,32}$/.test(admission) || !/^\d{6,12}$/.test(pin)) {
      return reply(400, { message: "Invalid admission number or PIN" });
    }

    const headers = {
      "X-Appwrite-Project": project,
      "X-Appwrite-Key": key,
      "Content-Type": "application/json"
    };
    const rowsUrl = (table) => `${endpoint}/tablesdb/${DB}/tables/${table}/rows`;
    const listRows = async (table, queries) => {
      const url = new URL(rowsUrl(table));
      for (const q of queries) url.searchParams.append("queries[]", JSON.stringify(q));
      const response = await fetch(url, { headers });
      if (!response.ok) throw new Error(`Database request failed (${response.status})`);
      return response.json();
    };
    const hashKey = (value) => createHash("sha256").update(value).digest("hex");
    const forwarded = String(req.headers?.["x-forwarded-for"] || req.headers?.["cf-connecting-ip"] || "unknown");
    const clientIp = forwarded.split(",")[0].trim().slice(0, 80) || "unknown";
    const attemptKeys = [
      hashKey(`admission:${admission.toUpperCase()}`),
      hashKey(`client:${clientIp}`)
    ];
    const since = new Date(Date.now() - 15 * 60 * 1000).toISOString();

    for (const attemptKey of attemptKeys) {
      const recent = await listRows(ATTEMPTS, [
        { method: "equal", attribute: "AttemptKey", values: [attemptKey] },
        { method: "greaterThan", attribute: "AttemptedAt", values: [since] },
        { method: "limit", values: [5] }
      ]);
      if ((recent.rows || []).length >= 5) {
        return reply(429, { message: "Too many attempts. Please wait 15 minutes and try again." });
      }
    }

    const recordFailedAttempt = async () => {
      const attemptedAt = new Date().toISOString();
      for (const attemptKey of attemptKeys) {
        const response = await fetch(rowsUrl(ATTEMPTS), {
          method: "POST",
          headers,
          body: JSON.stringify({ rowId: randomUUID(), data: { AttemptKey: attemptKey, AttemptedAt: attemptedAt } })
        });
        if (!response.ok) throw new Error(`Could not record failed login attempt (${response.status})`);
      }
    };

    const students = await listRows(STUDENTS, [
      { method: "equal", attribute: "StudentId", values: [admission] },
      { method: "limit", values: [1] }
    ]);
    const raw = students.rows?.[0];
    const student = raw?.data || raw;
    if (!student || student.IsActive === false || !student.PinHash) {
      await recordFailedAttempt();
      return reply(401, { message: "Admission number or PIN is incorrect" });
    }

    const parts = String(student.PinHash).split("$");
    if (parts.length !== 6 || parts[0] !== "scrypt") {
      await recordFailedAttempt();
      return reply(401, { message: "Admission number or PIN is incorrect" });
    }
    const [, n, r, p, saltText, hashText] = parts;
    const salt = Buffer.from(saltText, "base64url");
    const expected = Buffer.from(hashText, "base64url");
    const actual = await new Promise((resolve, reject) => {
      scrypt(pin, salt, expected.length, { N: Number(n), r: Number(r), p: Number(p) }, (e, value) => e ? reject(e) : resolve(value));
    });
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) {
      await recordFailedAttempt();
      return reply(401, { message: "Admission number or PIN is incorrect" });
    }

    const [marks, attendance] = await Promise.all([
      listRows(MARKS, [
        { method: "equal", attribute: "StudentId", values: [admission] },
        { method: "equal", attribute: "IsPublished", values: [true] },
        { method: "limit", values: [100] }
      ]),
      listRows(ATTENDANCE, [
        { method: "equal", attribute: "StudentId", values: [admission] },
        { method: "orderDesc", attribute: "AttendanceDate" },
        { method: "limit", values: [100] }
      ])
    ]);
    const results = (marks.rows || []).map(item => item.data || item);
    const attendanceRows = (attendance.rows || []).map(item => item.data || item);
    return reply(200, {
      studentName: student.studentName || "",
      admissionNumber: admission,
      results: results.map(m => ({
        subject: m.Subject,
        score: m.Score,
        examName: m.ExamName,
        academicYear: m.AcademicYear,
        term: m.Term,
        grade: m.Grade,
        className: m.Class
      })),
      attendance: attendanceRows.map(a => ({
        date: a.AttendanceDate,
        status: a.Status,
        remarks: a.Remarks || ""
      }))
    });
  } catch (e) {
    error(e?.stack || String(e));
    return reply(500, { message: "Unable to retrieve results right now" });
  }
};
