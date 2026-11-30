-- 03_roles.sql: group roles, login users, privileges, private-info views (owner: Whitney)
-- Passwords are the placeholder CHANGE_ME. Change them locally with \password <user>; never commit real ones.

SET client_min_messages = warning;

DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['student_role', 'ta_role', 'instructor_role', 'admin_role'] LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
END $$;

GRANT ta_role TO instructor_role;

DO $$
DECLARE
    u RECORD;
BEGIN
    FOR u IN
        SELECT db_user AS name, 'student_role' AS grp FROM school.students
        UNION
        SELECT staff_user, CASE staff_role WHEN 'ta' THEN 'ta_role' ELSE 'instructor_role' END
        FROM school.course_staff
        UNION
        SELECT 'admin_user', 'admin_role'
    LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = u.name) THEN
            EXECUTE format('CREATE ROLE %I LOGIN PASSWORD %L', u.name, 'CHANGE_ME');
        END IF;
        EXECUTE format('GRANT %I TO %I', u.grp, u.name);
        EXECUTE format('GRANT CONNECT ON DATABASE %I TO %I', current_database(), u.name);
    END LOOP;
END $$;

REVOKE ALL ON SCHEMA school FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA school FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA school FROM PUBLIC;

CREATE VIEW school.student_directory WITH (security_barrier = true) AS
SELECT DISTINCT s.student_id, s.first_name, s.last_name, s.email, e.course_id
FROM school.students s
JOIN school.enrollments e ON e.student_id = s.student_id
JOIN school.course_staff cs ON cs.course_id = e.course_id
WHERE cs.staff_user = current_user;

CREATE VIEW school.student_private_info WITH (security_barrier = true) AS
SELECT DISTINCT s.student_id, s.first_name, s.last_name, s.email, s.birth_date, s.phone, e.course_id
FROM school.students s
JOIN school.enrollments e ON e.student_id = s.student_id
JOIN school.course_staff cs ON cs.course_id = e.course_id
WHERE cs.staff_user = current_user AND cs.staff_role = 'instructor';

REVOKE ALL ON school.student_directory, school.student_private_info FROM PUBLIC;

GRANT USAGE ON SCHEMA school TO student_role, ta_role, instructor_role, admin_role;

GRANT SELECT ON school.courses, school.assignments, school.enrollments, school.grades TO student_role;

GRANT SELECT ON school.courses, school.course_staff, school.assignments,
                school.enrollments, school.grades, school.student_directory TO ta_role;
GRANT INSERT ON school.grades TO ta_role;
GRANT UPDATE (score, graded_at) ON school.grades TO ta_role;
GRANT USAGE ON SEQUENCE school.grades_grade_id_seq TO ta_role;

GRANT SELECT ON school.student_private_info TO instructor_role;
GRANT INSERT, UPDATE, DELETE ON school.assignments TO instructor_role;

GRANT ALL ON ALL TABLES IN SCHEMA school TO admin_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA school TO admin_role;
