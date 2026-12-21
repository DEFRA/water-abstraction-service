/* Revert the changes made in the up migration */

BEGIN;

-- 1. Drop the `set_date_updated`, `set_updated_at` and `set_modified` triggers from every table in the `water` schema they were added to
DO $$
DECLARE
  target RECORD;
BEGIN
  FOR target IN
    SELECT
      c.relname AS table_name,
      t.tgname AS trigger_name
    FROM
      pg_trigger t
    INNER JOIN
      pg_class c
      ON c.oid = t.tgrelid
    INNER JOIN
      pg_namespace n
      ON n.oid = c.relnamespace
    WHERE
      n.nspname = 'water'
      AND NOT t.tgisinternal
      AND t.tgname IN ('set_date_updated', 'set_updated_at', 'set_modified')
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON water.%I', target.trigger_name, target.table_name);
  END LOOP;
END
$$;

-- 2. Drop the trigger functions
DROP FUNCTION IF EXISTS water.set_date_updated();
DROP FUNCTION IF EXISTS water.set_updated_at();
DROP FUNCTION IF EXISTS water.set_modified();

-- 3. Drop the `updated_at` columns we added
ALTER TABLE water.ar_analysis_licences DROP COLUMN IF EXISTS updated_at;
ALTER TABLE water.billing_volumes DROP COLUMN IF EXISTS updated_at;
ALTER TABLE water.licence_unregistrations DROP COLUMN IF EXISTS updated_at;
ALTER TABLE water.notify_templates DROP COLUMN IF EXISTS updated_at;
ALTER TABLE water.scheduled_notification_categories DROP COLUMN IF EXISTS updated_at;

COMMIT;
