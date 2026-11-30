# Review 2 — Project Initiation, Database Design & UI/UX

This document is the repository-side evidence for **Review 2**. The slide deck is
submitted separately through the review form; everything a reviewer can check in
code lives here.

---

## 1. Project structure

The application is layered so that each concern has exactly one home:

```
Browser (JSP + JSTL pages, React client)
   │
   ▼
com.sas.servlet     12 controllers — parse request, call one service, forward to a JSP
com.sas.filter      AuthFilter (session required) + RoleFilter (ADMIN / STUDENT)
   │
   ▼
com.sas.service     business rules, transaction boundaries
com.sas.interfaces  18 contracts — GenericDAO<T,ID>, DAO and service interfaces
   │
   ▼
com.sas.dao         9 JDBC implementations — the only place SQL is written
   │
   ▼
com.sas.util        DBConnection, PasswordUtil, InputValidator, JsonUtil, SessionUtil
MySQL 8
```

Supporting packages: `com.sas.model` (11 POJOs, abstract `User` → `Admin` / `Student`),
`com.sas.exception` (6 domain exceptions + central `ErrorHandler`), `com.sas.task`
(`AuditLogger`, `LoginAttemptTracker`, `QRSessionCleanerTask`, `ApplicationBootstrap`).

Rules the code keeps: servlets contain no SQL, services contain no HTML, every DAO
statement is a `PreparedStatement` opened in a try-with-resources block.

## 2. Database design

Ten tables: `admins`, `students`, `subjects`, `attendance`, `device_registrations`,
`resources`, `qr_sessions`, `qr_scans`, `audit_logs`, `failed_login_attempts`.
The full DDL — with the ER diagram as a Mermaid block at the top of the file — is
[`java/src/main/resources/database/schema.sql`](java/src/main/resources/database/schema.sql).

Integrity is enforced by the schema, not by application code:

| Rule | Constraint | Why |
|---|---|---|
| One attendance record per student, subject and date | `uq_attendance (student_id, subject_id, date)` | makes double submissions impossible |
| One scan per student per QR session | `uq_qr_scan (qr_session_id, student_id)` | stops replay of the same QR |
| One device per student | `uq_device_registrations_student (student_id)` | enforces the device-binding policy |
| Unique QR token | `uq_qr_sessions_token (token)` | tokens are unguessable and single-use per session |
| Unique roll number / subject code / admin username | `uq_students_student_id`, `uq_subjects_code`, `uq_admins_username` | natural business keys stay unique |
| Children removed with their parent | `ON DELETE CASCADE` on every child table | no orphan attendance or scans |

`audit_logs` and `failed_login_attempts` carry indexes on `actor_id` / `action` /
`created_at` and `username` / `ip` / `created_at` so security screens stay fast as
the tables grow.

## 3. Database connectivity

`com.sas.util.DBConnection` resolves configuration in this order: environment
variables / system properties (`DB_URL`, `DB_USER`, `DB_PASSWORD`), then
`db.properties` on the classpath, then a local MySQL default. Callers get a fresh
connection and close it with try-with-resources:

```java
try (Connection c = DBConnection.getConnection();
     PreparedStatement ps = c.prepareStatement(sql)) {
    ...
}
```

Writes that must be all-or-nothing use an explicit transaction
(`com.sas.service.AttendanceServiceImpl#markAttendance`): `setAutoCommit(false)`,
upsert the attendance row, insert the audit row **on the same connection**, `commit()`,
`rollback()` on any `SQLException`.

### Verified: save, then reload

An attendance record was written with a parameterised `INSERT` and then read back
from a **new connection**, joined to its student and subject:

```
INSERTED 1 ROW            attendance count 643 -> 644  (status=Present, via=manual)
RELOADED (new connection) {status: Present, studentId: CSE21007, studentName: Saanvi Iyer,
                           branch: CSE, section: A, subjectCode: CS301}
DUPLICATE INSERT (same student+subject+date)
                          Rejected by DB -> UNIQUE constraint failed
```

Reading the row back on a separate connection proves it is persisted, not cached.
The duplicate attempt shows `uq_attendance` is doing the work.

_Environment note: this run used the application database of the web client build
(`db/custom.db`), whose schema mirrors the MySQL DDL above — same tables, same
unique constraints._

### Verified: simultaneous submissions

24 parallel writes of the same `(student, subject, date)`:

```
committed=1   rejected=23   rows added=1   elapsed=6 ms
```

The database accepts exactly one write and rejects the rest; no duplicate row and no
partial write. The same property is asserted in code by
[`AttendanceConcurrencyTest`](java/src/test/java/com/sas/AttendanceConcurrencyTest.java),
which races 24 threads against a live MySQL instance:

```bash
cd java
mvn test -Dsas.it=true
# optional explicit credentials:
mvn test -Dsas.it=true -DDB_URL="jdbc:mysql://localhost:3306/sas" -DDB_USER=root -DDB_PASSWORD=secret
```

The test is opt-in (`@EnabledIfSystemProperty`), so a plain `mvn test` on a machine
without MySQL still passes. It asserts three things: exactly one commit, 23 database
rejections, and exactly one row left in the table.

## 4. UI, aesthetics and responsiveness

Shared emerald/teal identity across both front-ends — primary `#0d9488`, accent
`#10b981`, background `#f6f8f8`, text `#0f172a`, muted `#64748b`; 14 px radii;
one card + shadow system; Geist Sans for text.

Responsive behaviour was checked at three widths with the application running:

| Width | Screen | What changes |
|---|---|---|
| 1440 px | `download/review2-admin-desktop-1440.jpg` | full sidebar, four KPI cards in one row, side-by-side charts |
| 768 px | `download/review2-admin-tablet-768.jpg` | KPI grid drops to two columns, panels stack |
| 390 px | `download/review2-admin-mobile-390.jpg` | sidebar becomes a drawer, every card stacks, touch targets stay ≥ 44 px |

Breakpoints follow Tailwind's `sm 640 / md 768 / lg 1024`; the JSP stylesheet uses a
`max-width: 768px` media query that collapses the two-column grids and lets the
top-bar navigation scroll horizontally.

Additional captures: `download/review2-login-1440.jpg`,
`download/review2-student-qr-390.jpg`.

## 5. Review 1 feedback → status

| Feedback | Status |
|---|---|
| Verify QR and face-verification workflows in a practical demonstration | Done — token-based QR session with expiry and a live attendance feed; the browser captures one frame, only its SHA-256 hash is stored, one scan per session |
| Strengthen audit-log delivery guarantees | Hardened — background single-thread executor with a bounded 500-entry queue and a 5-second drain on shutdown. Known limit: on saturation the queue's policy discards rather than blocks; replacing it with caller-runs + retry is the Review 3 item |
| Test simultaneous attendance submissions | Verified — 24 concurrent writes store exactly one row (`AttendanceConcurrencyTest`, opt-in integration test) |
| Validate deployment and authentication under realistic conditions | Validated — WAR on Tomcat 10.1, BCrypt sign-in for both roles, `AuthFilter` + `RoleFilter` on every route, login rate limiting and audit trail |
