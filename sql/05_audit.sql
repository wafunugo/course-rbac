-- 05_audit.sql : Grade-change audit log (owner: Sreya)
CREATE TABLE IF NOT EXISTS school.grade_audit (
  audit_id      bigserial PRIMARY KEY,
  grade_id      int,
  enrollment_id int,
  assignment_id int,
  operation     text NOT NULL CHECK (operation IN ('INSERT','UPDATE','DELETE')),
  old_score     numeric,
  new_score     numeric,
  changed_by    text NOT NULL,
  changed_at    timestamptz NOT NULL DEFAULT now()
);

-- SECURITY DEFINER: staff do not need INSERT on the audit table, so they cannot forge entries.
-- current_setting('role') reflects SET ROLE; it is 'none' for a direct login, so fall back to session_user.
CREATE OR REPLACE FUNCTION school.log_grade_change() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = school, pg_temp AS $$
DECLARE v_who text := COALESCE(NULLIF(current_setting('role'), 'none'), session_user);
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO grade_audit(grade_id, enrollment_id, assignment_id, operation, new_score, changed_by)
    VALUES (NEW.grade_id, NEW.enrollment_id, NEW.assignment_id, 'INSERT', NEW.score, v_who);
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.score IS DISTINCT FROM OLD.score THEN
      INSERT INTO grade_audit(grade_id, enrollment_id, assignment_id, operation, old_score, new_score, changed_by)
      VALUES (NEW.grade_id, NEW.enrollment_id, NEW.assignment_id, 'UPDATE', OLD.score, NEW.score, v_who);
    END IF;
  ELSE
    INSERT INTO grade_audit(grade_id, enrollment_id, assignment_id, operation, old_score, changed_by)
    VALUES (OLD.grade_id, OLD.enrollment_id, OLD.assignment_id, 'DELETE', OLD.score, v_who);
  END IF;
  RETURN NULL;   -- AFTER trigger, return value ignored
END $$;

DROP TRIGGER IF EXISTS trg_grade_audit ON school.grades;
CREATE TRIGGER trg_grade_audit
  AFTER INSERT OR UPDATE OR DELETE ON school.grades
  FOR EACH ROW EXECUTE FUNCTION school.log_grade_change();

-- Make the log append-only, even for the table owner
CREATE OR REPLACE FUNCTION school.block_audit_edit() RETURNS trigger
LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'grade_audit is append-only'; END $$;

DROP TRIGGER IF EXISTS trg_audit_immutable ON school.grade_audit;
CREATE TRIGGER trg_audit_immutable BEFORE UPDATE OR DELETE ON school.grade_audit
  FOR EACH ROW EXECUTE FUNCTION school.block_audit_edit();
DROP TRIGGER IF EXISTS trg_audit_notruncate ON school.grade_audit;
CREATE TRIGGER trg_audit_notruncate BEFORE TRUNCATE ON school.grade_audit
  FOR EACH STATEMENT EXECUTE FUNCTION school.block_audit_edit();

REVOKE ALL ON school.grade_audit FROM PUBLIC;
GRANT SELECT ON school.grade_audit TO admin_role;
