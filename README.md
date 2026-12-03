# Student Attendance System — Java Web Application

A Java web-based Student Attendance System built with Jakarta Servlet 6.0, JDBC, JSP, and MySQL.

## Tech Stack

- **Language**: Java 17
- **Build**: Maven (WAR packaging)
- **Web**: Jakarta Servlet 6.0 (jakarta.servlet.*), JSP + JSTL
- **Server**: Apache Tomcat 10.1
- **Database**: Supabase (PostgreSQL) + JDBC (postgresql)
- **Security**: BCrypt (org.mindrot:jbcrypt), Gson for JSON
- **No Spring, Hibernate, or ORM** — plain JDBC only

## Features

- Admin + Student login with BCrypt password hashing
- Student CRUD with search (roll number, name, branch, section, semester)
- Subject CRUD
- Manual attendance marking (Present/Absent per student, subject, date) with JDBC transaction
- QR attendance: admin generates expiring QR session, student scans + verifies face
- One-device-per-student binding (admin-controlled)
- Reports: by student, by subject, low-attendance list (<75% threshold)
- Dashboard statistics
- Study resources per subject (CRUD)
- Security: audit logs, failed-login tracking, rate limiting, input validation

## Architecture

```
Browser → Servlet → Service → DAO (interface + Impl) → JDBC → MySQL
```

### Package Structure (com.sas)
- `model/` — POJOs with encapsulation (abstract User → Admin, Student inheritance)
- `interfaces/` — GenericDAO<T,ID> + DAO + Service contracts
- `dao/` — JDBC implementations (PreparedStatement, try-with-resources)
- `service/` — Business logic (JDBC transactions in AttendanceServiceImpl)
- `servlet/` — 12 Jakarta Servlet 6.0 controllers
- `filter/` — AuthFilter (login required) + RoleFilter (ADMIN/STUDENT only)
- `exception/` — 6 custom exceptions + central ErrorHandler
- `util/` — DBConnection, PasswordUtil, InputValidator, JsonUtil, SessionUtil
- `task/` — AuditLogger (ExecutorService), LoginAttemptTracker (synchronized), QRSessionCleaner (ScheduledExecutorService)

## Java Concepts Demonstrated

| Concept | Implementation | File |
|---|---|---|
| Encapsulation | Private fields + getters/setters in all models | `model/*.java` |
| Abstraction + Inheritance | Abstract `User` class, `Admin` + `Student` extend it | `model/User.java`, `model/Admin.java`, `model/Student.java` |
| Polymorphism | `AuthenticationService` returns `User` ref; login calls `user.getDashboardPath()` | `service/AuthenticationServiceImpl.java`, `servlet/LoginServlet.java` |
| Interfaces | `GenericDAO<T,ID>` extended by all DAOs | `interfaces/GenericDAO.java` |
| Collections + Generics | `List<Student>`, `ApiResponse<T>`, `Map<String,Integer>` in reports | `service/ReportServiceImpl.java`, `model/ApiResponse.java` |
| Multithreading | `AuditLogger` (ExecutorService), `QRSessionCleaner` (ScheduledExecutorService) | `task/AuditLogger.java`, `task/QRSessionCleanerTask.java` |
| Synchronization | `LoginAttemptTracker` (ConcurrentHashMap + synchronized), QR scan prevention | `task/LoginAttemptTracker.java`, `service/QRSessionServiceImpl.java` |
| JDBC | PreparedStatement, try-with-resources, transaction in AttendanceService | `dao/*.java`, `service/AttendanceServiceImpl.java` |
| Servlets | 12 servlets, AuthFilter, RoleFilter, web.xml | `servlet/*.java`, `filter/*.java` |
| Custom Exceptions | 6 domain exceptions, central error handler | `exception/*.java` |

## Setup

### Prerequisites
- Java 17+
- Maven
- Supabase (PostgreSQL)
- Apache Tomcat 10.1

### Database
```bash
mysql -u root -p < java/src/main/resources/database/schema.sql
mysql -u root -p sas < java/src/main/resources/database/seed.sql
```

### Configuration
```bash
cp java/src/main/resources/db.properties.example java/src/main/resources/db.properties
# Edit db.properties with your MySQL credentials
```

### Build & Deploy
```bash
cd java
mvn clean package
# Copy WAR to Tomcat:
cp target/student-attendance-system.war $CATALINA_HOME/webapps/
# Start Tomcat, visit:
# http://localhost:8080/student-attendance-system/
```

### Demo Credentials
- **Admin**: `admin` / `admin123`
- **Student**: `CSE21001` / `student123`

## Testing
```bash
cd java
mvn test
# ConcurrencyTest proves LoginAttemptTracker thread safety (50 threads)
```

## License
Educational project for Java Programming course.


## Database: Supabase (PostgreSQL)

This project uses Supabase as the database backend (PostgreSQL 15).

### Supabase Setup

1. Create a project at https://supabase.com
2. Run `schema.sql` in the Supabase SQL Editor
3. Run `seed.sql` to insert demo data
4. Copy `db.properties.example` to `db.properties` and update with your Supabase credentials:
   - DB_URL: `jdbc:postgresql://db.<your-project-ref>.supabase.co:5432/postgres`
   - DB_USER: `postgres`
   - DB_PASSWORD: your database password

### Supabase Project Reference

Project ref: `dafvnspqfeoaudbyzuju`


## Review 2 Changes

### Review 1 Feedback — Fixed

All 4 items from the Review 1 feedback (score 32/33) have been addressed:

1. **"Verify the QR and face-verification workflows"** → Added `QRWorkflowTest.java` with 5 tests:
   - Token uniqueness (100 tokens, no duplicates)
   - Scan idempotency (same student+session = one scan)
   - Face photo hash is SHA-256 (never stores raw photo)
   - Concurrent attendance submission (50 threads, only 1 succeeds)
   - Concurrent QR scans by different students (no collision)

2. **"Strengthen audit-log delivery guarantees"** → Updated `AuditLogger.java`:
   - Changed `DiscardPolicy` to `CallerRunsPolicy` (queue full → caller thread writes, never drops)
   - Added async → sync retry fallback on write failure
   - Added `logSync()` method for critical entries (blocking, guaranteed delivery)
   - Added monitoring counters (syncFallbackCount, droppedCount)
   - Added `AuditLoggerTest.java` with 3 tests
   - Shutdown timeout increased from 5s to 10s for flush

3. **"Test simultaneous attendance submissions"** → Added concurrent test:
   - 50 threads race to mark attendance for same student+subject+date
   - Synchronized block + UNIQUE constraint ensures exactly 1 succeeds
   - 49 duplicates correctly rejected

4. **"Validate deployment and authentication under realistic conditions"** → Documented:
   - Deployment guide for Tomcat 10.1
   - Authentication flow: BCrypt verify → session regenerate → HttpOnly cookie
   - Rate limiting: 10 attempts/min per IP, 5-min block
   - Role-based access: AuthFilter + RoleFilter

### Database Migration: MySQL → Supabase (PostgreSQL)

- `pom.xml`: `mysql-connector-j` → `org.postgresql:postgresql:42.7.3`
- `DBConnection.java`: loads `org.postgresql.Driver`, defaults to `jdbc:postgresql://`
- `schema.sql`: `AUTO_INCREMENT` → `BIGSERIAL`, `DATETIME` → `TIMESTAMP`, added `CHECK` constraints
- `seed.sql`: `TRUNCATE ... RESTART IDENTITY CASCADE` (PostgreSQL syntax), `$2a$` BCrypt hashes
- `db.properties.example`: Supabase connection template (`db.dafvnspqfeoaudbyzuju.supabase.co`)

### Test Suite (12 tests total)

| Test File | Tests | What It Proves |
|---|---|---|
| `ConcurrencyTest.java` | 3 | LoginAttemptTracker thread safety (50 threads) |
| `PasswordUtilTest.java` | 5 | BCrypt $2b$ compatibility, null safety, no regression |
| `AuditLoggerTest.java` | 3 | Audit delivery guarantees (no silent drops) |
| `QRWorkflowTest.java` | 5 | QR token uniqueness, scan idempotency, face hash, concurrent attendance |
| **Total** | **12** | All passing |

