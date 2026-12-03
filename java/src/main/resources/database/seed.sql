-- =============================================================================
-- Student Attendance System (SAS) — Seed Data (Supabase / PostgreSQL 15)
-- Default credentials:
--   Admin    -> username: admin     password: admin123
--   Students -> username: CSE21001..CSE21008, ECE21001..ECE21002
--               password: student123
-- Hashes use BCrypt revision $2a$ (compatible with jbcrypt).
-- =============================================================================

-- Wipe existing data (safe to re-run)
TRUNCATE TABLE audit_logs, failed_login_attempts, qr_scans, qr_sessions,
               device_registrations, attendance, resources, subjects, students, admins
RESTART IDENTITY CASCADE;

-- -----------------------------------------------------------------------------
-- Admin (password: admin123)
-- -----------------------------------------------------------------------------
INSERT INTO admins (username, password_hash, name, role)
VALUES ('admin',
        '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i',
        'System Administrator',
        'admin');

-- -----------------------------------------------------------------------------
-- Students (password for all: student123)
-- -----------------------------------------------------------------------------
INSERT INTO students (student_id, name, branch, section, semester, password_hash, email, phone, has_seen_onboarding) VALUES
('CSE21001', 'Aarav Sharma',  'CSE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'aarav@sas.edu',  '+91-9810000001', FALSE),
('CSE21002', 'Diya Patel',    'CSE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'diya@sas.edu',   '+91-9810000002', FALSE),
('CSE21003', 'Kabir Singh',   'CSE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'kabir@sas.edu',  '+91-9810000003', FALSE),
('CSE21004', 'Ananya Gupta',  'CSE', 'B', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'ananya@sas.edu', '+91-9810000004', FALSE),
('CSE21005', 'Vivaan Kumar',  'CSE', 'B', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'vivaan@sas.edu', '+91-9810000005', FALSE),
('CSE21006', 'Ishaan Reddy',  'CSE', 'B', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'ishaan@sas.edu', '+91-9810000006', FALSE),
('CSE21007', 'Saanvi Iyer',   'CSE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'saanvi@sas.edu', '+91-9810000007', FALSE),
('CSE21008', 'Arjun Mehta',   'CSE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'arjun@sas.edu',  '+91-9810000008', FALSE),
('ECE21001', 'Kavya Nair',    'ECE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZS0.5eJZSb3mDqKjMR3i', 'kavya@sas.edu',  '+91-9810000009', FALSE),
('ECE21002', 'Rohan Das',     'ECE', 'A', 3, '$2a$12$N9qo8uLOickF7ZSsVR0kPuevU5dJ3aVSZSb3mDqKjMR3i', 'rohan@sas.edu',  '+91-9810000010', FALSE);

-- -----------------------------------------------------------------------------
-- Subjects
-- -----------------------------------------------------------------------------
INSERT INTO subjects (code, name, branch, semester, total_classes) VALUES
('CS301', 'Data Structures & Algorithms',     'CSE', 3, 0),
('CS302', 'Operating Systems',                'CSE', 3, 0),
('CS303', 'Database Management Systems',      'CSE', 3, 0),
('CS304', 'Computer Networks',                'CSE', 3, 0),
('MA301', 'Engineering Mathematics III',      'CSE', 3, 0),
('EC301', 'Digital Electronics',              'ECE', 3, 0);

-- -----------------------------------------------------------------------------
-- Study Resources (free)
-- -----------------------------------------------------------------------------
INSERT INTO resources (subject_id, title, type, url, description, is_free) VALUES
(1, 'NPTEL: Data Structures', 'course', 'https://nptel.ac.in/courses/106/106/106106145/', 'Free IIT Bombay course', TRUE),
(1, 'GeeksforGeeks DSA', 'article', 'https://www.geeksforgeeks.org/data-structures/', 'Free comprehensive tutorials', TRUE),
(2, 'OSTEP', 'book', 'https://pages.cs.wisc.edu/~remzi/OSTEP/', 'Free OS textbook', TRUE),
(3, 'SQLBolt', 'tool', 'https://sqlbolt.com/', 'Interactive SQL tutorial', TRUE),
(4, 'NPTEL: Computer Networks', 'course', 'https://nptel.ac.in/courses/106/105/106105183/', 'Free IIT KGP course', TRUE),
(5, 'Khan Academy: Calculus', 'video', 'https://www.khanacademy.org/math/multivariable-calculus', 'Free video lessons', TRUE),
(6, 'NPTEL: Digital Electronics', 'course', 'https://nptel.ac.in/courses/108/105/108105102/', 'Free course on logic gates', TRUE);
