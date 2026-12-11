-- =====================================================================
-- Step 5 (optional): Reporting views for Power BI
-- If you connect Power BI directly to MySQL, load these views instead of
-- the raw tables — the heavy lifting is already done in SQL.
-- =====================================================================

USE pmo_analytics;

-- Monthly earned vs billed per project (feeds the Revenue & UBR page)
DROP VIEW IF EXISTS vw_project_monthly_finance;
CREATE VIEW vw_project_monthly_finance AS
SELECT
    e.project_id,
    e.month,
    e.earned_usd,
    COALESCE(b.billed_usd, 0)                 AS billed_usd,
    e.earned_usd - COALESCE(b.billed_usd, 0)  AS ubr_usd
FROM (
    SELECT t.project_id, t.work_month AS month,
           SUM(t.hours_logged * r.bill_rate_usd_hr) AS earned_usd
    FROM vw_timesheets_clean t
    JOIN resources r ON t.resource_id = r.resource_id
    WHERE t.is_billable = 1
    GROUP BY t.project_id, t.work_month
) e
LEFT JOIN (
    SELECT project_id, service_month AS month, SUM(billed_amount_usd) AS billed_usd
    FROM invoices
    GROUP BY project_id, service_month
) b ON e.project_id = b.project_id AND e.month = b.month;

-- Utilization per resource per month (feeds the Resources page)
DROP VIEW IF EXISTS vw_resource_utilization;
CREATE VIEW vw_resource_utilization AS
SELECT
    t.resource_id,
    t.project_id,
    t.work_month,
    SUM(t.hours_logged)                                             AS total_hours,
    SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END) AS billable_hours
FROM vw_timesheets_clean t
GROUP BY t.resource_id, t.project_id, t.work_month;

-- Milestone health per project (feeds the Delivery page)
DROP VIEW IF EXISTS vw_milestone_summary;
CREATE VIEW vw_milestone_summary AS
SELECT
    project_id,
    COUNT(*)                                              AS total_milestones,
    SUM(CASE WHEN status = 'On Time' THEN 1 ELSE 0 END)   AS on_time_count,
    SUM(CASE WHEN status = 'Delayed' THEN 1 ELSE 0 END)   AS delayed_count,
    SUM(CASE WHEN status = 'Open'    THEN 1 ELSE 0 END)   AS open_count
FROM milestones
GROUP BY project_id;
