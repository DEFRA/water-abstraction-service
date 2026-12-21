/*
  Currently, keeping a record's 'last updated' timestamp correct relies on every bit of code (and every data fix) that
  updates it remembering to also set `date_updated`, `updated_at` or `modified`. When this is missed the timestamp
  becomes inaccurate.

  To resolve this, we are moving the responsibility to the database. This migration

  - adds an `updated_at` column to the tables in the `water` schema that are missing one
  - creates a trigger function for each of the 'last updated' column names we use
  - adds a `BEFORE UPDATE` trigger to every table in the `water` schema (except those we have chosen to exclude) that
    sets the relevant column to the current timestamp whenever a record is updated

  If an update explicitly sets the 'last updated' column, for example, a data fix that needs it to be a specific value,
  the trigger will leave that value as is.
*/

BEGIN;

-- 1. Add an `updated_at` column to the tables that don't have a 'last updated' column
ALTER TABLE water.ar_analysis_licences ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE water.billing_volumes ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE water.licence_unregistrations ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE water.notify_templates ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;
ALTER TABLE water.scheduled_notification_categories ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- 2. Create a trigger function for each of the 'last updated' column names we use. If the column is unchanged we assume
-- the update didn't set it, so we set it to now. Otherwise, we keep the value the update explicitly set.
CREATE OR REPLACE FUNCTION water.set_date_updated()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.date_updated IS NOT DISTINCT FROM OLD.date_updated THEN
    NEW.date_updated := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION water.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.updated_at IS NOT DISTINCT FROM OLD.updated_at THEN
    NEW.updated_at := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION water.set_modified()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.modified IS NOT DISTINCT FROM OLD.modified THEN
    NEW.modified := NOW();
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Add a trigger to each table in the `water` schema that has a 'last updated' column, excluding those we don't want
-- one on. The trigger is named after the column, for example, `set_date_updated`, and calls the matching function.
DO $$
DECLARE
  target RECORD;
BEGIN
  FOR target IN
    SELECT
      c.table_name,
      c.column_name
    FROM
      information_schema.columns c
    INNER JOIN
      information_schema.tables t
      ON t.table_schema = c.table_schema
      AND t.table_name = c.table_name
    WHERE
      c.table_schema = 'water'
      AND t.table_type = 'BASE TABLE'
      AND c.column_name IN ('date_updated', 'updated_at', 'modified')
      AND c.table_name NOT IN (
        'archive',
        'config',
        'job',
        'migrations',
        'task_config',
        'version'
      )
  LOOP
    EXECUTE format(
      'CREATE TRIGGER set_%1$s BEFORE UPDATE ON water.%2$I FOR EACH ROW EXECUTE FUNCTION water.set_%1$s()',
      target.column_name,
      target.table_name
    );
  END LOOP;
END
$$;

COMMIT;
