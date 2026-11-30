-- 01_tables.sql: schema and tables (owner: Whitney)

SET client_min_messages = warning;

DROP SCHEMA IF EXISTS school CASCADE;
CREATE SCHEMA school;

CREATE TABLE school.students (
    student_id   INT PRIMARY KEY,
    db_user      VARCHAR(50)  NOT NULL UNIQUE,
    first_name   VARCHAR(50)  NOT NULL,
    last_name    VARCHAR(50)  NOT NULL,
    email        VARCHAR(100) NOT NULL UNIQUE,
    birth_date   DATE         NOT NULL,
    phone        VARCHAR(20),
    CHECK (email LIKE '%@%'),
    CHECK (birth_date < CURRENT_DATE)
);

CREATE TABLE school.courses (
    course_id    INT PRIMARY KEY,
    course_code  VARCHAR(20)  NOT NULL UNIQUE,
    title        VARCHAR(100) NOT NULL,
    semester     VARCHAR(20)  NOT NULL
);

CREATE TABLE school.course_staff (
    staff_id     INT PRIMARY KEY,
    staff_user   VARCHAR(50)  NOT NULL,
    full_name    VARCHAR(100) NOT NULL,
    course_id    INT          NOT NULL REFERENCES school.courses(course_id) ON DELETE CASCADE,
    staff_role   VARCHAR(20)  NOT NULL CHECK (staff_role IN ('instructor', 'ta')),
    UNIQUE (staff_user, course_id)
);

CREATE TABLE school.enrollments (
    enrollment_id INT PRIMARY KEY,
    student_id    INT  NOT NULL REFERENCES school.students(student_id) ON DELETE CASCADE,
    course_id     INT  NOT NULL REFERENCES school.courses(course_id) ON DELETE CASCADE,
    enrolled_on   DATE NOT NULL DEFAULT CURRENT_DATE,
    UNIQUE (student_id, course_id)
);

CREATE TABLE school.assignments (
    assignment_id INT PRIMARY KEY,
    course_id     INT          NOT NULL REFERENCES school.courses(course_id) ON DELETE CASCADE,
    title         VARCHAR(100) NOT NULL,
    max_points    NUMERIC(5,2) NOT NULL CHECK (max_points > 0),
    due_date      DATE         NOT NULL
);

CREATE TABLE school.grades (
    grade_id      SERIAL PRIMARY KEY,
    enrollment_id INT          NOT NULL REFERENCES school.enrollments(enrollment_id) ON DELETE CASCADE,
    assignment_id INT          NOT NULL REFERENCES school.assignments(assignment_id) ON DELETE CASCADE,
    score         NUMERIC(5,2) CHECK (score >= 0),
    graded_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (enrollment_id, assignment_id)
);

CREATE INDEX idx_course_staff_user  ON school.course_staff(staff_user);
CREATE INDEX idx_enrollments_course ON school.enrollments(course_id);
CREATE INDEX idx_assignments_course ON school.assignments(course_id);
CREATE INDEX idx_grades_assignment  ON school.grades(assignment_id);
