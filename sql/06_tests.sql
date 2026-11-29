-- 06_tests.sql : Allowed/denied verification (owners: Sreya + Whitney)
-- Run as the database owner/superuser (needs SET ROLE to each test user).
-- Each test runs as the role, is rolled back afterwards, and is recorded in school.test_results.
-- "denied" = permission error OR zero rows visible/changed (RLS filters silently).
-- EDIT the user names and course ids below to match 02_data.sql.

CREATE TABLE IF NOT EXISTS school.test_results (
  test_id     serial PRIMARY KEY,
  role_tested text, description text, expected text, actual text,
  passed      boolean, detail text, run_at timestamptz DEFAULT now());
TRUNCATE school.test_results RESTART IDENTITY;

CREATE OR REPLACE FUNCTION school.run_test(p_role text, p_desc text, p_sql text, p_expected text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE v_actual text; v_rows bigint := 0; v_detail text;
BEGIN
  EXECUTE format('SET LOCAL ROLE %I', p_role);
  BEGIN
    EXECUTE p_sql;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    v_actual := CASE WHEN v_rows > 0 THEN 'allowed' ELSE 'denied' END;
    v_detail := v_rows || ' row(s)';
    RAISE EXCEPTION 'rollback test' USING ERRCODE = 'RB001';   -- undo any data change
  EXCEPTION
    WHEN SQLSTATE 'RB001' THEN NULL;
    WHEN insufficient_privilege THEN v_actual := 'denied'; v_detail := SQLERRM;
    WHEN OTHERS THEN v_actual := 'error'; v_detail := SQLSTATE || ': ' || SQLERRM;
  END;
  RESET ROLE;
  INSERT INTO school.test_results(role_tested, description, expected, actual, passed, detail)
  VALUES (p_role, p_desc, p_expected, v_actual, v_actual = p_expected, v_detail);
END $$;

-- Assumed sample users: stu_alice (student 1), ta_tom + ins_ivy (course 1), ins_ian (course 2), admin_user
-- Student
SELECT school.run_test('stu_alice','Student reads own grades',
  'SELECT * FROM school.grades','allowed');
SELECT school.run_test('stu_alice','Student reads another student''s grades',
  'SELECT 1 FROM school.grades g JOIN school.enrollments e USING (enrollment_id) WHERE e.student_id <> 1','denied');
SELECT school.run_test('stu_alice','Student changes own grade',
  'UPDATE school.grades SET score = 100','denied');
SELECT school.run_test('stu_alice','Student reads audit log',
  'SELECT * FROM school.grade_audit','denied');
-- TA (course 1)
SELECT school.run_test('ta_tom','TA reads grades in assigned course',
  'SELECT 1 FROM school.grades g JOIN school.assignments a USING (assignment_id) WHERE a.course_id = 1','allowed');
SELECT school.run_test('ta_tom','TA reads grades in other course',
  'SELECT 1 FROM school.grades g JOIN school.assignments a USING (assignment_id) WHERE a.course_id = 2','denied');
SELECT school.run_test('ta_tom','TA grades in assigned course',
  'UPDATE school.grades SET score = score + 1 WHERE assignment_id IN (SELECT assignment_id FROM school.assignments WHERE course_id = 1)','allowed');
SELECT school.run_test('ta_tom','TA grades in other course',
  'UPDATE school.grades SET score = score + 1 WHERE assignment_id IN (SELECT assignment_id FROM school.assignments WHERE course_id = 2)','denied');
SELECT school.run_test('ta_tom','TA reads student birth date',
  'SELECT birth_date FROM school.students','denied');
SELECT school.run_test('ta_tom','TA inserts grade in other course',
  'INSERT INTO school.grades(enrollment_id, assignment_id, score) SELECT 1, assignment_id, 50 FROM school.assignments WHERE course_id = 2 LIMIT 1','denied');
-- Instructor
SELECT school.run_test('ins_ivy','Instructor reads own course grades',
  'SELECT 1 FROM school.grades g JOIN school.assignments a USING (assignment_id) WHERE a.course_id = 1','allowed');
SELECT school.run_test('ins_ivy','Instructor reads other course grades',
  'SELECT 1 FROM school.grades g JOIN school.assignments a USING (assignment_id) WHERE a.course_id = 2','denied');
SELECT school.run_test('ins_ivy','Instructor changes grade in own course',
  'UPDATE school.grades SET score = score + 1 WHERE assignment_id IN (SELECT assignment_id FROM school.assignments WHERE course_id = 1)','allowed');
SELECT school.run_test('ins_ivy','Instructor moves grade into another course (WITH CHECK)',
  'UPDATE school.grades SET assignment_id = (SELECT min(assignment_id) FROM school.assignments WHERE course_id = 2) WHERE assignment_id IN (SELECT assignment_id FROM school.assignments WHERE course_id = 1)','denied');
SELECT school.run_test('ins_ivy','Instructor deletes audit rows',
  'DELETE FROM school.grade_audit','denied');
SELECT school.run_test('ins_ian','Other instructor reads course 1 grades',
  'SELECT 1 FROM school.grades g JOIN school.assignments a USING (assignment_id) WHERE a.course_id = 1','denied');
-- Admin
SELECT school.run_test('admin_user','Admin reads all grades','SELECT * FROM school.grades','allowed');
SELECT school.run_test('admin_user','Admin reads audit log','SELECT count(*) FROM school.grade_audit','allowed');

-- Results (screenshot this for the report)
SELECT test_id, role_tested, description, expected, actual,
       CASE WHEN passed THEN 'PASS' ELSE 'FAIL' END AS result
FROM school.test_results ORDER BY test_id;

-- Audit demo (NOT rolled back; run in psql as a real login, e.g. \c coursedb ins_ivy):
--   UPDATE school.grades SET score = 95 WHERE grade_id = 1;
-- then as admin_user:  SELECT * FROM school.grade_audit ORDER BY audit_id DESC LIMIT 5;
