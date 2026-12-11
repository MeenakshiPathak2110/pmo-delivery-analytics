-- =====================================================================
-- PMO Delivery & Revenue Analytics
-- Step 1: Create the database and tables
-- Written for MySQL 8 (MySQL Workbench). Run this file first.
-- =====================================================================

CREATE DATABASE IF NOT EXISTS pmo_analytics;
USE pmo_analytics;

DROP VIEW IF EXISTS vw_project_monthly_finance;
DROP VIEW IF EXISTS vw_milestone_summary;
DROP VIEW IF EXISTS vw_resource_utilization;
DROP TABLE IF EXISTS raid_log;
DROP TABLE IF EXISTS invoices;
DROP TABLE IF EXISTS milestones;
DROP TABLE IF EXISTS timesheets;
DROP TABLE IF EXISTS resources;
DROP TABLE IF EXISTS projects;

-- One row per project
CREATE TABLE projects (
    project_id          VARCHAR(10)  PRIMARY KEY,
    project_name        VARCHAR(100) NOT NULL,
    client_name         VARCHAR(100) NOT NULL,
    business_unit       VARCHAR(50),
    project_manager     VARCHAR(50),
    start_date          DATE,
    end_date            DATE,
    contract_value_usd  DECIMAL(12,2),
    billing_type        VARCHAR(20)          -- 'T&M' or 'Fixed Price'
);

-- One row per employee / contractor
CREATE TABLE resources (
    resource_id         VARCHAR(10)  PRIMARY KEY,
    resource_name       VARCHAR(100) NOT NULL,
    role                VARCHAR(50),
    location            VARCHAR(50),
    bill_rate_usd_hr    DECIMAL(8,2),        -- what the client pays per hour
    cost_rate_usd_hr    DECIMAL(8,2),        -- what the resource costs per hour
    join_date           DATE,
    status              VARCHAR(10)          -- 'Active' or 'Exited'
);

-- Hours logged by each resource on a project each month
-- (contains a few deliberate data-quality problems to clean up)
CREATE TABLE timesheets (
    timesheet_id        VARCHAR(10)  PRIMARY KEY,
    resource_id         VARCHAR(10),
    project_id          VARCHAR(10),
    work_month          CHAR(7),             -- format 'YYYY-MM'
    hours_logged        DECIMAL(6,1),        -- can be NULL or negative in raw data
    is_billable         TINYINT,             -- 1 = billable, 0 = non-billable
    FOREIGN KEY (resource_id) REFERENCES resources(resource_id),
    FOREIGN KEY (project_id)  REFERENCES projects(project_id)
);

-- Project milestones: planned vs actual
CREATE TABLE milestones (
    milestone_id        VARCHAR(10)  PRIMARY KEY,
    project_id          VARCHAR(10),
    milestone_name      VARCHAR(100),
    planned_date        DATE,
    actual_date         DATE,                -- NULL while still open
    status              VARCHAR(20),         -- 'On Time', 'Delayed', 'Open'
    delay_days          INT,                 -- negative = finished early
    FOREIGN KEY (project_id) REFERENCES projects(project_id)
);

-- Invoices raised to the client
CREATE TABLE invoices (
    invoice_id          VARCHAR(10)  PRIMARY KEY,
    project_id          VARCHAR(10),
    service_month       CHAR(7),             -- month the work was done
    invoice_date        DATE,
    billed_amount_usd   DECIMAL(12,2),
    payment_status      VARCHAR(20),         -- 'Paid', 'Pending', 'Overdue'
    days_to_pay         INT,
    FOREIGN KEY (project_id) REFERENCES projects(project_id)
);

-- RAID log (Risks & Issues)
CREATE TABLE raid_log (
    raid_id             VARCHAR(10)  PRIMARY KEY,
    project_id          VARCHAR(10),
    raid_type           VARCHAR(10),         -- 'Risk' or 'Issue'
    category            VARCHAR(30),
    severity            VARCHAR(10),         -- 'High', 'Medium', 'Low'
    raised_date         DATE,
    closed_date         DATE,
    status              VARCHAR(10),         -- 'Open' or 'Closed'
    FOREIGN KEY (project_id) REFERENCES projects(project_id)
);
