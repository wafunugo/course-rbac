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
- [TODO: OS you tested on]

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

2. Set demo passwords locally before running `03_roles.sql`. **Do not commit real passwords.** The scripts use placeholders such as `CHANGE_ME`; replace them on your own machine only. [TODO: confirm how 03_roles.sql handles passwords.]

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
| student_role | [TODO: e.g. stu_alice, stu_bob] | Read own enrollments and grades |
| ta_role | [TODO: e.g. ta_tom] | Read and grade assigned course; no private student columns |
| instructor_role | [TODO: e.g. ins_ivy, ins_ian] | Read and grade own courses |
| admin_role | [TODO: e.g. admin_user] | Everything, including the audit log |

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
| Whitney Afunugo | [TODO: update to match who wrote what, e.g. tables, sample data, roles, private-info view] |
| Sreya Veeramachaneni | Row-level security (`04_rls.sql`), audit log and trigger (`05_audit.sql`), test script (`06_tests.sql`) |
| Both | Test cases, README |

## Links

- Final report: [TODO]
- Demo video: [TODO]
