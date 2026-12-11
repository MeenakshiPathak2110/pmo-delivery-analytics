-- =====================================================================
-- Step 4: Business analysis — 10 questions a PMO lead would ask
-- Uses the clean timesheet view created in 03_data_quality_checks.sql
--
-- Key definitions
--   Earned revenue  = billable hours x bill rate (work done, can be billed)
--   Billed revenue  = amount actually invoiced to the client
--   Unbilled Revenue (UBR) = earned revenue - billed revenue
--   Utilization %   = billable hours / total hours
-- =====================================================================

USE pmo_analytics;

-- ---------------------------------------------------------------------
-- Q1. Portfolio headline KPIs
-- Skills: JOIN, SUM, CASE, subquery
-- ---------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM projects)                                   AS total_projects,
    (SELECT COUNT(*) FROM resources WHERE status = 'Active')          AS active_resources,
    SUM(t.hours_logged)                                               AS total_hours,
    SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END)   AS billable_hours,
    ROUND(SUM(CASE WHEN t.is_billable = 1
                   THEN t.hours_logged * r.bill_rate_usd_hr ELSE 0 END), 0) AS earned_revenue_usd,
    (SELECT ROUND(SUM(billed_amount_usd), 0) FROM invoices)           AS billed_revenue_usd
FROM vw_timesheets_clean t
JOIN resources r ON t.resource_id = r.resource_id;

-- ---------------------------------------------------------------------
-- Q2. Revenue, cost and gross margin by project
-- Skills: multi-table JOIN, GROUP BY, calculated columns
-- ---------------------------------------------------------------------
SELECT
    p.project_id,
    p.project_name,
    p.client_name,
    ROUND(SUM(CASE WHEN t.is_billable = 1
                   THEN t.hours_logged * r.bill_rate_usd_hr ELSE 0 END), 0) AS earned_revenue_usd,
    ROUND(SUM(t.hours_logged * r.cost_rate_usd_hr), 0)                      AS cost_usd,
    ROUND(100.0 * (SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged * r.bill_rate_usd_hr ELSE 0 END)
                 - SUM(t.hours_logged * r.cost_rate_usd_hr))
          / SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged * r.bill_rate_usd_hr ELSE 0 END), 1)
                                                                            AS gross_margin_pct
FROM vw_timesheets_clean t
JOIN resources r ON t.resource_id = r.resource_id
JOIN projects  p ON t.project_id  = p.project_id
GROUP BY p.project_id, p.project_name, p.client_name
ORDER BY gross_margin_pct;

-- ---------------------------------------------------------------------
-- Q3. Unbilled Revenue (UBR) by project — which projects are under-billed?
-- Skills: CTEs (WITH), LEFT JOIN, COALESCE
-- ---------------------------------------------------------------------
WITH earned AS (
    SELECT t.project_id,
           SUM(t.hours_logged * r.bill_rate_usd_hr) AS earned_usd
    FROM vw_timesheets_clean t
    JOIN resources r ON t.resource_id = r.resource_id
    WHERE t.is_billable = 1
    GROUP BY t.project_id
),
billed AS (
    SELECT project_id, SUM(billed_amount_usd) AS billed_usd
    FROM invoices
    GROUP BY project_id
)
SELECT
    p.project_id,
    p.project_name,
    ROUND(e.earned_usd, 0)                                   AS earned_usd,
    ROUND(COALESCE(b.billed_usd, 0), 0)                      AS billed_usd,
    ROUND(e.earned_usd - COALESCE(b.billed_usd, 0), 0)       AS ubr_usd,
    ROUND(100.0 * (e.earned_usd - COALESCE(b.billed_usd, 0)) / e.earned_usd, 1) AS ubr_pct
FROM earned e
JOIN projects p     ON e.project_id = p.project_id
LEFT JOIN billed b  ON e.project_id = b.project_id
ORDER BY ubr_usd DESC;

-- ---------------------------------------------------------------------
-- Q4. Monthly earned vs billed, with month-on-month growth and running UBR
-- Skills: window functions LAG() and SUM() OVER (running total)
-- ---------------------------------------------------------------------
WITH monthly_earned AS (
    SELECT t.work_month AS month,
           SUM(t.hours_logged * r.bill_rate_usd_hr) AS earned_usd
    FROM vw_timesheets_clean t
    JOIN resources r ON t.resource_id = r.resource_id
    WHERE t.is_billable = 1
    GROUP BY t.work_month
),
monthly_billed AS (
    SELECT service_month AS month, SUM(billed_amount_usd) AS billed_usd
    FROM invoices
    GROUP BY service_month
)
SELECT
    e.month,
    ROUND(e.earned_usd, 0)                       AS earned_usd,
    ROUND(COALESCE(b.billed_usd, 0), 0)          AS billed_usd,
    ROUND(100.0 * (e.earned_usd - LAG(e.earned_usd) OVER (ORDER BY e.month))
          / LAG(e.earned_usd) OVER (ORDER BY e.month), 1)   AS earned_mom_growth_pct,
    ROUND(SUM(e.earned_usd - COALESCE(b.billed_usd, 0))
          OVER (ORDER BY e.month), 0)            AS cumulative_ubr_usd
FROM monthly_earned e
LEFT JOIN monthly_billed b ON e.month = b.month
ORDER BY e.month;

-- ---------------------------------------------------------------------
-- Q5. Resource utilization — who is below the 85% target?
-- Skills: CASE for flags, HAVING-style filtering via ORDER BY
-- ---------------------------------------------------------------------
SELECT
    r.resource_id,
    r.resource_name,
    r.role,
    SUM(t.hours_logged)                                             AS total_hours,
    SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END) AS billable_hours,
    ROUND(100.0 * SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END)
          / SUM(t.hours_logged), 1)                                 AS utilization_pct,
    CASE WHEN 100.0 * SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END)
              / SUM(t.hours_logged) < 85
         THEN 'Below Target' ELSE 'On Target' END                   AS utilization_flag
FROM vw_timesheets_clean t
JOIN resources r ON t.resource_id = r.resource_id
GROUP BY r.resource_id, r.resource_name, r.role
ORDER BY utilization_pct;

-- ---------------------------------------------------------------------
-- Q6. Utilization by role
-- Skills: GROUP BY on a dimension, AVG
-- ---------------------------------------------------------------------
SELECT
    r.role,
    COUNT(DISTINCT r.resource_id)                                   AS headcount,
    ROUND(100.0 * SUM(CASE WHEN t.is_billable = 1 THEN t.hours_logged ELSE 0 END)
          / SUM(t.hours_logged), 1)                                 AS utilization_pct,
    ROUND(AVG(r.bill_rate_usd_hr), 1)                               AS avg_bill_rate_usd
FROM vw_timesheets_clean t
JOIN resources r ON t.resource_id = r.resource_id
GROUP BY r.role
ORDER BY utilization_pct DESC;

-- ---------------------------------------------------------------------
-- Q7. Milestone health — on-time % and average delay per project
-- Skills: conditional aggregation, filtering out open milestones
-- ---------------------------------------------------------------------
SELECT
    p.project_name,
    p.project_manager,
    COUNT(*)                                                          AS completed_milestones,
    SUM(CASE WHEN m.status = 'On Time' THEN 1 ELSE 0 END)             AS on_time,
    ROUND(100.0 * SUM(CASE WHEN m.status = 'On Time' THEN 1 ELSE 0 END) / COUNT(*), 1)
                                                                      AS on_time_pct,
    ROUND(AVG(CASE WHEN m.delay_days > 0 THEN m.delay_days END), 1)   AS avg_delay_days_when_late
FROM milestones m
JOIN projects p ON m.project_id = p.project_id
WHERE m.status <> 'Open'
GROUP BY p.project_name, p.project_manager
ORDER BY on_time_pct;

-- ---------------------------------------------------------------------
-- Q8. The 2 most-delayed milestones for each project manager
-- Skills: RANK() window function with PARTITION BY (a "top N per group").
-- RANK() keeps ties, so a manager can show more than 2 rows if delays are equal.
-- ---------------------------------------------------------------------
SELECT project_manager, project_name, milestone_name, delay_days
FROM (
    SELECT p.project_manager, p.project_name, m.milestone_name, m.delay_days,
           RANK() OVER (PARTITION BY p.project_manager ORDER BY m.delay_days DESC) AS delay_rank
    FROM milestones m
    JOIN projects p ON m.project_id = p.project_id
    WHERE m.status = 'Delayed'
) ranked
WHERE delay_rank <= 2
ORDER BY project_manager, delay_rank;

-- ---------------------------------------------------------------------
-- Q9. RAID summary — open high-severity items by project
-- Skills: pivot with CASE, HAVING
-- ---------------------------------------------------------------------
SELECT
    p.project_name,
    SUM(CASE WHEN rl.status = 'Open' THEN 1 ELSE 0 END)                           AS open_items,
    SUM(CASE WHEN rl.status = 'Open' AND rl.severity = 'High' THEN 1 ELSE 0 END)  AS open_high,
    SUM(CASE WHEN rl.status = 'Closed' THEN 1 ELSE 0 END)                         AS closed_items
FROM raid_log rl
JOIN projects p ON rl.project_id = p.project_id
GROUP BY p.project_name
HAVING SUM(CASE WHEN rl.status = 'Open' THEN 1 ELSE 0 END) > 0
ORDER BY open_high DESC, open_items DESC;

-- ---------------------------------------------------------------------
-- Q10. Receivables — how much is pending or overdue, by client?
-- Skills: JOIN, filtering with IN, GROUP BY
-- ---------------------------------------------------------------------
SELECT
    p.client_name,
    COUNT(*)                                                               AS invoices,
    ROUND(SUM(CASE WHEN i.payment_status = 'Pending' THEN i.billed_amount_usd ELSE 0 END), 0) AS pending_usd,
    ROUND(SUM(CASE WHEN i.payment_status = 'Overdue' THEN i.billed_amount_usd ELSE 0 END), 0) AS overdue_usd,
    ROUND(AVG(i.days_to_pay), 1)                                           AS avg_days_to_pay
FROM invoices i
JOIN projects p ON i.project_id = p.project_id
GROUP BY p.client_name
ORDER BY overdue_usd DESC;
