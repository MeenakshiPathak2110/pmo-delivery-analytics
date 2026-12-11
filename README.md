# PMO Delivery & Revenue Analytics | SQL + Power BI

An end-to-end analytics project that tracks **project delivery health, resource utilization, revenue and Unbilled Revenue (UBR)** across a portfolio of 8 engineering projects. It uses **MySQL** for data modelling, cleaning and analysis, and **Power BI** for an interactive 4-page dashboard.

> **Note:** All data is **synthetic** (generated for this project). The company, client and employee names are fictional.

---

**Project walkthrough:** open [`docs/project_flow.html`](docs/project_flow.html) for a visual tour of the whole pipeline.

## Business problem

A delivery organisation runs several client projects at the same time. The PMO needs to answer:

1. Are we **billing** for all the work we deliver, or is revenue piling up as Unbilled Revenue (UBR)?
2. Which projects have the **lowest margins**?
3. Are people **utilized** well, and who is below the 85% billable target?
4. Are **milestones** landing on time?
5. Which **risks and issues** are still open, and how much money is **overdue** from clients?

## Tools & skills

| Area | What was used |
|---|---|
| **SQL (MySQL 8)** | Table design with primary/foreign keys, JOINs, GROUP BY / HAVING, CASE, subqueries, **CTEs**, **window functions** (`ROW_NUMBER`, `RANK`, `LAG`, running `SUM() OVER`), views |
| **Data quality** | Checks for NULLs, negative values, duplicates and orphan records, plus a cleaned reporting view |
| **Power BI** | Power Query cleaning, star-schema data model, **DAX measures** (`CALCULATE`, `SUMX`, `RELATED`, `DIVIDE`, cumulative totals), conditional formatting, slicers, page navigation |

## Dataset (6 tables)

| Table | Rows | Description |
|---|---|---|
| `projects` | 8 | Project, client, business unit, PM, contract value, billing type |
| `resources` | 40 | Employees with role, location, bill rate and cost rate |
| `timesheets` | 396 | Monthly hours per resource per project (includes deliberate data errors) |
| `milestones` | 40 | Planned vs actual milestone dates and delay in days |
| `invoices` | 77 | Invoices raised per project per month, with payment status |
| `raid_log` | 36 | Risks and issues with severity and status |

```
resources ─┐                   ┌─ milestones
           ├── timesheets ── projects ── invoices
                               └─ raid_log
```

## Project structure

```
pmo-delivery-analytics/
├── data/                       # 6 CSV files
├── sql/
│   ├── 01_create_tables.sql    # database + tables
│   ├── 02_insert_data.sql      # loads all data
│   ├── 03_data_quality_checks.sql
│   ├── 04_business_analysis.sql  # 10 business questions
│   └── 05_views_for_powerbi.sql
├── powerbi/
│   ├── POWER_BI_BUILD_GUIDE.md
│   └── PMO_Delivery_Analytics.pbix
└── images/                     # dashboard screenshots
```

## Key insights

- **$1.68M earned vs $1.44M billed**, which leaves **$242K (14.4%) in Unbilled Revenue**.
- **52% of all UBR built up in just the last two months** (Nov–Dec), a clear billing backlog to clear before year-end.
- **Post-Silicon Debug Tools** has the highest UBR rate (**24.7%**) and should be prioritised for invoicing.
- Overall utilization is **89.5%**, but **15 of 40 resources are below the 85% target**. Project Coordinators are the lowest role at 82.9%.
- Gross margin ranges from **20.8% (EV Controller Software) to 32.3% (Chip Validation Automation)**.
- Only **38% of completed milestones landed on time**. Infotainment QA missed all 4 of its completed milestones.
- **$115K is overdue** from clients, and 62% of it sits with one client (Northwind Semiconductors).
- Data-quality checks found and removed **6 bad timesheet rows** (2 blanks, 1 negative and 3 duplicates).

## Dashboard

### Page 1: Executive Overview
![Executive Overview](images/page1_overview.png)

### Page 2: Revenue & UBR
![Revenue and UBR](images/page2_revenue.png)

### Page 3: Resources & Utilization
![Resources](images/page3_resources.png)

### Page 4: Delivery & Risks
![Delivery and Risks](images/page4_delivery.png)

## Sample SQL: cumulative UBR with window functions

```sql
WITH monthly_earned AS (
    SELECT t.work_month AS month, SUM(t.hours_logged * r.bill_rate_usd_hr) AS earned_usd
    FROM vw_timesheets_clean t
    JOIN resources r ON t.resource_id = r.resource_id
    WHERE t.is_billable = 1
    GROUP BY t.work_month
),
monthly_billed AS (
    SELECT service_month AS month, SUM(billed_amount_usd) AS billed_usd
    FROM invoices GROUP BY service_month
)
SELECT e.month,
       ROUND(e.earned_usd, 0) AS earned_usd,
       ROUND(COALESCE(b.billed_usd, 0), 0) AS billed_usd,
       ROUND(SUM(e.earned_usd - COALESCE(b.billed_usd, 0)) OVER (ORDER BY e.month), 0) AS cumulative_ubr_usd
FROM monthly_earned e
LEFT JOIN monthly_billed b ON e.month = b.month
ORDER BY e.month;
```

## How to run it

1. Install **MySQL 8** and **MySQL Workbench**.
2. Run the files in `sql/` in order, from `01` to `05`.
3. Open `powerbi/PMO_Delivery_Analytics.pbix` in Power BI Desktop. To build it yourself, follow `powerbi/POWER_BI_BUILD_GUIDE.md`.

## Recommendations

1. Hold a weekly **UBR review** with finance and invoice anything older than 30 days.
2. Move resources below 85% utilization onto projects with open demand.
3. Add a **2-week early-warning check** for milestones on Infotainment QA and Firmware Regression Suite.
4. Escalate overdue invoices with Northwind Semiconductors through the account manager.

---

**Author:** Meenakshi Pathak · [LinkedIn](https://linkedin.com/in/meenakshi-pathak-507a11233)
