-- 04_rls.sql : Row-level security (owner: Sreya)
-- Assumes 01-03 created: school.students(student_id, db_user, ...),
-- school.course_staff(course_id, staff_user, staff_role), school.enrollments,
-- school.assignments(assignment_id, course_id), school.grades(grade_id, enrollment_id, assignment_id, score)
-- and group roles student_role, ta_role, instructor_role, admin_role.
-- Each login user is a member of one group role; students.db_user / course_staff.staff_user hold the login name.

-- Helper functions. SECURITY DEFINER is safe here because they only read tables that have no RLS.
-- NOTE: current_user inside a SECURITY DEFINER function is the function owner, so the policies
-- pass current_user in as an argument instead of the function reading it.
CREATE OR REPLACE FUNCTION school.student_id_of(p_user text) RETURNS int
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = school, pg_temp AS $$
  SELECT student_id FROM school.students WHERE db_user = p_user $$;

CREATE OR REPLACE FUNCTION school.is_course_staff(p_user text, p_course int) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = school, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM school.course_staff
                 WHERE staff_user = p_user AND course_id = p_course) $$;

REVOKE ALL ON FUNCTION school.student_id_of(text), school.is_course_staff(text, int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION school.student_id_of(text), school.is_course_staff(text, int)
  TO student_role, ta_role, instructor_role, admin_role;

ALTER TABLE school.enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE school.enrollments FORCE  ROW LEVEL SECURITY;   -- owner is subject to policies too
ALTER TABLE school.grades      ENABLE ROW LEVEL SECURITY;
ALTER TABLE school.grades      FORCE  ROW LEVEL SECURITY;

DROP POLICY IF EXISTS enr_student ON school.enrollments;
DROP POLICY IF EXISTS enr_staff   ON school.enrollments;
DROP POLICY IF EXISTS enr_admin   ON school.enrollments;
DROP POLICY IF EXISTS gr_student  ON school.grades;
DROP POLICY IF EXISTS gr_staff_sel ON school.grades;
DROP POLICY IF EXISTS gr_staff_upd ON school.grades;
DROP POLICY IF EXISTS gr_staff_ins ON school.grades;
DROP POLICY IF EXISTS gr_admin    ON school.grades;

-- enrollments
CREATE POLICY enr_student ON school.enrollments FOR SELECT TO student_role
  USING (student_id = school.student_id_of(current_user));
CREATE POLICY enr_staff ON school.enrollments FOR SELECT TO ta_role, instructor_role
  USING (school.is_course_staff(current_user, course_id));
CREATE POLICY enr_admin ON school.enrollments FOR ALL TO admin_role
  USING (true) WITH CHECK (true);

-- grades: students read own rows (the subquery is itself filtered by enr_student)
CREATE POLICY gr_student ON school.grades FOR SELECT TO student_role
  USING (enrollment_id IN (SELECT enrollment_id FROM school.enrollments));

-- grades: TAs and instructors only for courses they are assigned to
CREATE POLICY gr_staff_sel ON school.grades FOR SELECT TO ta_role, instructor_role
  USING (school.is_course_staff(current_user,
         (SELECT a.course_id FROM school.assignments a WHERE a.assignment_id = grades.assignment_id)));
CREATE POLICY gr_staff_upd ON school.grades FOR UPDATE TO ta_role, instructor_role
  USING (school.is_course_staff(current_user,
         (SELECT a.course_id FROM school.assignments a WHERE a.assignment_id = grades.assignment_id)))
  WITH CHECK (school.is_course_staff(current_user,
         (SELECT a.course_id FROM school.assignments a WHERE a.assignment_id = grades.assignment_id)));
CREATE POLICY gr_staff_ins ON school.grades FOR INSERT TO ta_role, instructor_role
  WITH CHECK (school.is_course_staff(current_user,
         (SELECT a.course_id FROM school.assignments a WHERE a.assignment_id = grades.assignment_id)));

CREATE POLICY gr_admin ON school.grades FOR ALL TO admin_role
  USING (true) WITH CHECK (true);
