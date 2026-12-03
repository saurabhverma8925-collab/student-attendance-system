-- =============================================================================
-- Student Attendance System (SAS) — Database Schema (Supabase / PostgreSQL 15)
-- =============================================================================
-- ER Diagram (Mermaid):
--
--   erDiagram
--       admins ||--o{ audit_logs : "writes"
--       students ||--o{ attendance : "has"
--       subjects ||--o{ attendance : "has"
--       students ||--o{ qr_scans : "scans"
--       subjects ||--o{ qr_sessions : "has"
--       qr_sessions ||--o{ qr_scans : "contains"
--       students ||--o| device_registrations : "owns"
--       subjects ||--o{ resources : "has"
--
--       admins {
--           BIGINT id PK
--           VARCHAR username UK
--           VARCHAR password_hash
--           VARCHAR name
--           VARCHAR role
--           TIMESTAMP created_at
--       }
--       students {
--           BIGINT id PK
--           VARCHAR student_id UK
--           VARCHAR name
--           VARCHAR branch
--           VARCHAR section
--           INT semester
--           VARCHAR password_hash
--           VARCHAR email
--           VARCHAR phone
--           VARCHAR device_fingerprint
--           TIMESTAMP device_registered_at
--           BOOLEAN has_seen_onboarding
--           TIMESTAMP created_at
--           TIMESTAMP updated_at
--       }
--       subjects {
--           BIGINT id PK
--           VARCHAR code UK
--           VARCHAR name
--           VARCHAR branch
--           INT semester
--           INT total_classes
--           TIMESTAMP created_at
--       }
--       attendance {
--           BIGINT id PK
--           BIGINT student_id FK
--           BIGINT subject_id FK
--           DATE date
--           VARCHAR status
--           VARCHAR marked_by
--           VARCHAR marked_via
--           TIMESTAMP created_at
--       }
--       device_registrations {
--           BIGINT id PK
--           BIGINT student_id FK
--           VARCHAR device_fingerprint
--           VARCHAR user_agent
--           TIMESTAMP registered_at
--       }
--       resources {
--           BIGINT id PK
--           BIGINT subject_id FK
--           VARCHAR title
--           VARCHAR type
--           VARCHAR url
--           TEXT description
--           BOOLEAN is_free
--           TIMESTAMP created_at
--       }
--       qr_sessions {
--           BIGINT id PK
--           VARCHAR token UK
--           BIGINT subject_id FK
--           DATE date
--           VARCHAR created_by
--           TIMESTAMP expires_at
--           BOOLEAN is_active
--           TIMESTAMP created_at
--       }
--       qr_scans {
--           BIGINT id PK
--           BIGINT qr_session_id FK
--           BIGINT student_id FK
--           BIGINT subject_id FK
--           DATE date
--           BOOLEAN face_verified
--           VARCHAR captured_photo_hash
--           TIMESTAMP created_at
--       }
--       audit_logs {
--           BIGINT id PK
--           VARCHAR actor_id
--           VARCHAR actor_role
--           VARCHAR action
--           VARCHAR target
--           VARCHAR ip
--           VARCHAR user_agent
--           TEXT details
--           TIMESTAMP created_at
--       }
--       failed_login_attempts {
--           BIGINT id PK
--           VARCHAR username
--           VARCHAR role
--           VARCHAR ip
--           VARCHAR user_agent
--           TIMESTAMP created_at
--       }
-- =============================================================================

CREATE TABLE IF NOT EXISTS admins (
    id              BIGSERIAL PRIMARY KEY,
    username        VARCHAR(50) UNIQUE NOT NULL,
    password_hash   VARCHAR(255) NOT NULL,
    name            VARCHAR(100) NOT NULL,
    role            VARCHAR(20) DEFAULT 'admin',
    created_at      TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS students (
    id                  BIGSERIAL PRIMARY KEY,
    student_id          VARCHAR(30) UNIQUE NOT NULL,
    name                VARCHAR(100) NOT NULL,
    branch              VARCHAR(20) NOT NULL,
    section             VARCHAR(5) NOT NULL,
    semester            INT NOT NULL CHECK (semester BETWEEN 1 AND 12),
    password_hash       VARCHAR(255) NOT NULL,
    email               VARCHAR(254),
    phone               VARCHAR(20),
    device_fingerprint  VARCHAR(255),
    device_registered_at TIMESTAMP,
    has_seen_onboarding BOOLEAN DEFAULT FALSE,
    created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS subjects (
    id            BIGSERIAL PRIMARY KEY,
    code          VARCHAR(20) UNIQUE NOT NULL,
    name          VARCHAR(100) NOT NULL,
    branch        VARCHAR(20) NOT NULL,
    semester      INT NOT NULL,
    total_classes INT DEFAULT 0,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS attendance (
    id          BIGSERIAL PRIMARY KEY,
    student_id  BIGINT NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    subject_id  BIGINT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    date        DATE NOT NULL,
    status      VARCHAR(10) NOT NULL CHECK (status IN ('Present', 'Absent')),
    marked_by   VARCHAR(50),
    marked_via  VARCHAR(20) DEFAULT 'manual',
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_attendance UNIQUE (student_id, subject_id, date)
);

CREATE TABLE IF NOT EXISTS device_registrations (
    id                BIGSERIAL PRIMARY KEY,
    student_id        BIGINT UNIQUE NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    device_fingerprint VARCHAR(255) NOT NULL,
    user_agent        VARCHAR(500),
    registered_at     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS resources (
    id          BIGSERIAL PRIMARY KEY,
    subject_id  BIGINT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    title       VARCHAR(200) NOT NULL,
    type        VARCHAR(20) NOT NULL,
    url         VARCHAR(500) NOT NULL,
    description TEXT,
    is_free     BOOLEAN DEFAULT TRUE,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS qr_sessions (
    id          BIGSERIAL PRIMARY KEY,
    token       VARCHAR(64) UNIQUE NOT NULL,
    subject_id  BIGINT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    date        DATE NOT NULL,
    created_by  VARCHAR(50),
    expires_at  TIMESTAMP NOT NULL,
    is_active   BOOLEAN DEFAULT TRUE,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS qr_scans (
    id                  BIGSERIAL PRIMARY KEY,
    qr_session_id       BIGINT NOT NULL REFERENCES qr_sessions(id) ON DELETE CASCADE,
    student_id          BIGINT NOT NULL REFERENCES students(id) ON DELETE CASCADE,
    subject_id          BIGINT NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
    date                DATE NOT NULL,
    face_verified       BOOLEAN DEFAULT TRUE,
    captured_photo_hash VARCHAR(255),
    created_at          TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_qr_scan UNIQUE (qr_session_id, student_id)
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id          BIGSERIAL PRIMARY KEY,
    actor_id    VARCHAR(50),
    actor_role  VARCHAR(20),
    action      VARCHAR(100),
    target      VARCHAR(50),
    ip          VARCHAR(50),
    user_agent  VARCHAR(500),
    details     TEXT,
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_audit_actor ON audit_logs(actor_id);
CREATE INDEX IF NOT EXISTS idx_audit_action ON audit_logs(action);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs(created_at);

CREATE TABLE IF NOT EXISTS failed_login_attempts (
    id          BIGSERIAL PRIMARY KEY,
    username    VARCHAR(100),
    role        VARCHAR(20),
    ip          VARCHAR(50),
    user_agent  VARCHAR(500),
    created_at  TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS idx_failed_username ON failed_login_attempts(username);
CREATE INDEX IF NOT EXISTS idx_failed_ip ON failed_login_attempts(ip);
CREATE INDEX IF NOT EXISTS idx_failed_created ON failed_login_attempts(created_at);
