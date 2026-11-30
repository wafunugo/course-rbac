# course-rbac

# course-rbac: Role-Based Access Control for a University Course Database

CSCE 4355 – Database Administration | Team 2

**Team:** Whitney Afunugo, Sreya Veeramachaneni

## Overview

A university course system stores grades and private student information, and students, TAs, instructors, and admins all use the same database. This project enforces who can see and change what **inside PostgreSQL**, so the rules hold no matter how someone connects.

What it demonstrates:

1. Students see only their own grades and cannot change them.
2. TAs and instructors see and grade only the courses they are assigned to.
3. TAs cannot see private student data (birth date, phone number).
4. Every grade change is written to an append-only audit log (who, when, old score, new score).
5. A test script proves each role is allowed or denied exactly as planned.

DBA concepts used: roles and privileges (GRANT/REVOKE), least privilege, row-level security, views, auditing with triggers, and test verification.

## Prerequisites

- PostgreSQL 16
- `psql` (pgAdmin is optional)
- A database superuser or owner account (the test script needs to switch to each test role)
- MAC OS

## Repository Structure

```
course-rbac/
  README.md
  sql/
    01_tables.sql    schema and 6 tables, keys, constraints
    02_data.sql      made-up sample data
    03_roles.sql     4 roles, login users, GRANT/REVOKE, private-info view
    04_rls.sql       row-level security policies and helper functions
    05_audit.sql     audit table and grade-change trigger
    06_tests.sql     allowed/denied tests, results table
    run_all.sql      runs 01-06 in order
  docs/              architecture diagram, ER diagram, test results
  report/            final report
```

## Setup

1. Create an empty database (as a superuser):

   ```
   psql -U postgres -c "CREATE DATABASE coursedb;"
   ```

2. Login users are created with the placeholder password `CHANGE_ME`. After the build, set real demo passwords locally with `\password <user>` in psql. **Do not commit real passwords.**

3. Build everything with one command, run from the `sql/` folder:

   ```
   psql -U postgres -d coursedb -f run_all.sql
   ```

   Or run the scripts one at a time, in order:

   ```
   psql -U postgres -d coursedb -f 01_tables.sql
   psql -U postgres -d coursedb -f 02_data.sql
   psql -U postgres -d coursedb -f 03_roles.sql
   psql -U postgres -d coursedb -f 04_rls.sql
   psql -U postgres -d coursedb -f 05_audit.sql
   psql -U postgres -d coursedb -f 06_tests.sql
   ```

   Each script can be re-run; the policies and triggers drop and recreate themselves.

## Roles and Sample Users

| Group role | Sample login users | Can do |
|---|---|---|
| student_role | stu_alice, stu_bob, stu_03 to stu_50 | Read own enrollments and grades |
| ta_role | ta_tom (course 1), ta_tina (course 2) | Read and grade assigned course; no private student columns |
| instructor_role | ins_ivy (course 1), ins_ian (course 2) | Read and grade own courses; private student info for own course; manage assignments |
| admin_role | admin_user | Everything, including the audit log |

Instructors inherit every `ta_role` privilege. TAs and instructors read student names through the `school.student_directory` view, which has no private columns. Instructors also get `school.student_private_info` (birth date and phone) for their own course only.

## Running the Tests

`06_tests.sql` acts as each role, tries each action, and records **allowed** or **denied** against the expected result. The final query prints a PASS/FAIL table:

```
psql -U postgres -d coursedb -f sql/06_tests.sql
```

Every test should show PASS. Always test as the four roles, never as the table owner, because owners and superusers bypass row-level security. Tests are rolled back, so they do not change your data.

## Demonstration Scenarios

Connect as each user with `psql -U <user> -d coursedb` (or `SET ROLE <user>;` as a superuser).

1. **Permission denied (student):** as a student, run `UPDATE school.grades SET score = 100;` and get "permission denied".
2. **Private columns (TA):** as a TA, run `SELECT birth_date FROM school.students;` and get "permission denied".
3. **Row-level security:** as two different students run `SELECT * FROM school.grades;` and each sees only their own rows. As a TA, you see only your assigned course.
4. **Audit log:** as an instructor, run `UPDATE school.grades SET score = 95 WHERE grade_id = 1;`. Then, as admin, run `SELECT * FROM school.grade_audit ORDER BY audit_id DESC LIMIT 5;` to see who changed it, when, and the old and new score.
5. **Tamper-proof log:** as admin, try `UPDATE school.grade_audit SET new_score = 0;` and see it rejected.
6. **Full test run:** run `06_tests.sql` and show every test passing.

## Limitations

- Sample data only; no real student data.
- Out of scope: a web or app front end, single sign-on, encryption, backup/recovery, and performance tuning.
- Policies match the database login name to names stored in the data, and superusers bypass row-level security.

## Team Contributions

| Member | Modules |
|---|---|
| Whitney Afunugo | Tables (`01_tables.sql`), sample data (`02_data.sql`), roles, permissions, and private-info views (`03_roles.sql`), `run_all.sql` |
| Sreya Veeramachaneni | Row-level security (`04_rls.sql`), audit log and trigger (`05_audit.sql`), test script (`06_tests.sql`) |
| Both | Test cases, README |

## Links

- Final report: https://myunt-my.sharepoint.com/:w:/r/personal/sreyaveeramachaneni_my_unt_edu/Documents/Final%20Project%20Report.docx?d=wd7579ca7357b40c6a0bd7853e684a705&csf=1&web=1&e=6X8aCU
  
- Demo video: https://vimeo.com/1251178533?share=copy&fl=sv&fe=ci
