/*
  https://eaflood.atlassian.net/browse/WATER-5962

  It was recently noted that our submit return submission journey in
  [water-abstraction-system](https://github.com/DEFRA/water-abstraction-system) allowed users to alter the received date
  of a return log whilst editing the submission. The received date is held against the return log, not the submission,
  and should not be amended once set.

  We've now [blocked being able to do this](https://github.com/DEFRA/water-abstraction-system/pull/3846), but there
  valid times when the business need to correct the received date, plus the 'due' and 'sent' dates

  But the changes must be audited: the primary reason we needed to block it in return submissions.

  Therefore, we need a table where we can track the changes should we ever receive an inquiry about the return log
  dates.
*/

CREATE TABLE water.return_log_date_changes (
  id uuid PRIMARY KEY DEFAULT public.gen_random_uuid(),
  return_log_id uuid NOT NULL,
  date_type TEXT NOT NULL,
  date_before DATE,
  date_after DATE,
  created_at timestamptz DEFAULT CURRENT_TIMESTAMP NOT NULL,
  created_by uuid NOT NULL
);
