-- 02_data.sql: made-up sample data (owner: Whitney)
-- 50 students, 2 courses, 2 instructors, 2 TAs

INSERT INTO school.courses (course_id, course_code, title, semester) VALUES
    (1, 'CSCE 3110', 'Data Structures and Algorithms', 'Fall 2026'),
    (2, 'CSCE 4350', 'Introduction to Database Systems', 'Fall 2026');

INSERT INTO school.students (student_id, db_user, first_name, last_name, email, birth_date, phone)
SELECT
    i,
    CASE i WHEN 1 THEN 'stu_alice' WHEN 2 THEN 'stu_bob' ELSE 'stu_' || LPAD(i::text, 2, '0') END,
    (ARRAY['Alice','Bob','Mia','Noah','Zoe','Ethan','Lily','Mason','Chloe','Lucas'])[(i - 1) % 10 + 1],
    (ARRAY['Smith','Garcia','Nguyen','Patel','Johnson'])[((i - 1) / 10) % 5 + 1],
    'student' || LPAD(i::text, 2, '0') || '@example.edu',
    DATE '2002-01-01' + (i * 37) % 1500,
    '940-555-' || LPAD((1000 + i)::text, 4, '0')
FROM generate_series(1, 50) AS i;

INSERT INTO school.course_staff (staff_id, staff_user, full_name, course_id, staff_role) VALUES
    (1, 'ins_ivy',  'Dr. Ivy Lopez',   1, 'instructor'),
    (2, 'ins_ian',  'Dr. Ian Carter',  2, 'instructor'),
    (3, 'ta_tom',   'Tom Shah',        1, 'ta'),
    (4, 'ta_tina',  'Tina Kim',        2, 'ta');

INSERT INTO school.enrollments (enrollment_id, student_id, course_id, enrolled_on)
SELECT ROW_NUMBER() OVER (ORDER BY course_id, student_id), student_id, course_id, DATE '2026-08-24'
FROM (
    SELECT s AS student_id, 1 AS course_id FROM generate_series(1, 30) s
    UNION ALL
    SELECT s, 2 FROM generate_series(21, 50) s
) e;

INSERT INTO school.assignments (assignment_id, course_id, title, max_points, due_date) VALUES
    (1, 1, 'Homework 1', 100, '2026-09-15'),
    (2, 1, 'Midterm Exam', 100, '2026-10-13'),
    (3, 1, 'Final Project', 100, '2026-12-01'),
    (4, 2, 'Homework 1', 100, '2026-09-17'),
    (5, 2, 'Midterm Exam', 100, '2026-10-15'),
    (6, 2, 'Final Project', 100, '2026-12-03');

INSERT INTO school.grades (enrollment_id, assignment_id, score, graded_at)
SELECT e.enrollment_id, a.assignment_id,
       60 + (e.student_id * 7 + a.assignment_id * 13) % 41,
       a.due_date + INTERVAL '3 days'
FROM school.enrollments e
JOIN school.assignments a ON a.course_id = e.course_id
WHERE a.due_date < DATE '2026-11-15'
ORDER BY e.enrollment_id, a.assignment_id;
