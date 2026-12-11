-- =====================================================================
-- Step 3: Data quality checks and cleaning
-- Real PMO data is messy. These checks find the problems, and the view
-- at the end gives a clean version of the timesheets to analyse.
-- =====================================================================

USE pmo_analytics;

-- Check 1: Row counts in every table (quick sanity check after loading)
SELECT 'projects'   AS table_name, COUNT(*) AS row_count FROM projects
UNION ALL SELECT 'resources',  COUNT(*) FROM resources
UNION ALL SELECT 'timesheets', COUNT(*) FROM timesheets
UNION ALL SELECT 'milestones', COUNT(*) FROM milestones
UNION ALL SELECT 'invoices',   COUNT(*) FROM invoices
UNION ALL SELECT 'raid_log',   COUNT(*) FROM raid_log;

-- Check 2: Missing (NULL) hours in timesheets
SELECT timesheet_id, resource_id, project_id, work_month, hours_logged
FROM timesheets
WHERE hours_logged IS NULL;

-- Check 3: Impossible values (negative hours)
SELECT timesheet_id, resource_id, project_id, work_month, hours_logged
FROM timesheets
WHERE hours_logged < 0;

-- Check 4: Duplicate timesheet entries
-- (same person, same project, same month entered more than once)
SELECT resource_id, project_id, work_month, COUNT(*) AS times_entered
FROM timesheets
GROUP BY resource_id, project_id, work_month
HAVING COUNT(*) > 1;

-- Check 5: Timesheets that point to a resource or project that does not exist
SELECT t.timesheet_id
FROM timesheets t
LEFT JOIN resources r ON t.resource_id = r.resource_id
LEFT JOIN projects  p ON t.project_id  = p.project_id
WHERE r.resource_id IS NULL OR p.project_id IS NULL;

-- ---------------------------------------------------------------------
-- Cleaning: a view that keeps only valid, de-duplicated timesheet rows.
-- ROW_NUMBER() numbers each duplicate group 1, 2, 3... and we keep row 1.
-- ---------------------------------------------------------------------
DROP VIEW IF EXISTS vw_timesheets_clean;

CREATE VIEW vw_timesheets_clean AS
SELECT timesheet_id, resource_id, project_id, work_month, hours_logged, is_billable
FROM (
    SELECT t.*,
           ROW_NUMBER() OVER (PARTITION BY resource_id, project_id, work_month
                              ORDER BY timesheet_id) AS rn
    FROM timesheets t
) ranked
WHERE rn = 1
  AND hours_logged IS NOT NULL
  AND hours_logged > 0;

-- How many rows did cleaning remove?
SELECT (SELECT COUNT(*) FROM timesheets)          AS raw_rows,
       (SELECT COUNT(*) FROM vw_timesheets_clean) AS clean_rows,
       (SELECT COUNT(*) FROM timesheets)
     - (SELECT COUNT(*) FROM vw_timesheets_clean) AS rows_removed;
