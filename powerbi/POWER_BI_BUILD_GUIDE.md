# Power BI Build Guide

This guide builds a 4-page dashboard from the CSV files in `/data`. You need **Power BI Desktop** (free, Windows; download it from the Microsoft Store).

Expected time: 3–4 hours on the first attempt.

---

## Step 1: Load the data

1. Open Power BI Desktop and click **Get Data → Text/CSV**.
2. Load all six files from the `data` folder one at a time: `projects`, `resources`, `timesheets`, `milestones`, `invoices`, `raid_log`.
3. On the preview screen, click **Transform Data** (not Load) so you can clean the data first.

## Step 2: Clean the data in Power Query

Power Query is Power BI's cleaning tool. Make these changes:

| Table | Column | What to do |
|---|---|---|
| timesheets | `work_month` | Set the type to **Text**. Power BI may guess Date, and that breaks the month matching. |
| invoices | `service_month` | Set the type to **Text**. |
| timesheets | `hours_logged` | Set the type to **Decimal Number**. |
| timesheets | `hours_logged` | Filter it: untick `null`, then use **Number Filters → Greater Than → 0**. This removes blanks and negative hours. |
| timesheets | (whole table) | Select `resource_id`, `project_id` and `work_month` together (Ctrl+click), then right-click → **Remove Duplicates**. |
| all tables | date columns | Check that `start_date`, `planned_date`, `invoice_date` and so on are typed as **Date**. |

When you're done, the `timesheets` table should have **390 rows** (down from 396). This is the same cleaning that the SQL file `03_data_quality_checks.sql` does.

Click **Close & Apply**.

## Step 3: Add a Months table so one slicer filters everything

Go to **Modeling → New Table** and paste:

```DAX
Months =
DISTINCT (
    UNION (
        SELECTCOLUMNS ( timesheets, "Month", timesheets[work_month] ),
        SELECTCOLUMNS ( invoices,   "Month", invoices[service_month] )
    )
)
```

## Step 4: Create the relationships (Model view)

Open **Model view** (the third icon on the left). Drag between the fields to connect them. Every relationship is many-to-one (*:1).

| From (many side) | To (one side) |
|---|---|
| timesheets[resource_id] | resources[resource_id] |
| timesheets[project_id] | projects[project_id] |
| timesheets[work_month] | Months[Month] |
| invoices[project_id] | projects[project_id] |
| invoices[service_month] | Months[Month] |
| milestones[project_id] | projects[project_id] |
| raid_log[project_id] | projects[project_id] |

Power BI may create some of these automatically. Delete any it creates between the wrong columns.

## Step 5: Create the DAX measures

First create an empty table to hold the measures: **Home → Enter Data**, name it `_Measures` and click Load. Then select it and click **New Measure** for each measure below.

```DAX
Total Hours = SUM ( timesheets[hours_logged] )

Billable Hours = CALCULATE ( [Total Hours], timesheets[is_billable] = 1 )

Utilization % = DIVIDE ( [Billable Hours], [Total Hours] )

Earned Revenue =
SUMX (
    FILTER ( timesheets, timesheets[is_billable] = 1 ),
    timesheets[hours_logged] * RELATED ( resources[bill_rate_usd_hr] )
)

Cost =
SUMX ( timesheets, timesheets[hours_logged] * RELATED ( resources[cost_rate_usd_hr] ) )

Gross Margin % = DIVIDE ( [Earned Revenue] - [Cost], [Earned Revenue] )

Billed Revenue = SUM ( invoices[billed_amount_usd] )

UBR = [Earned Revenue] - [Billed Revenue]

UBR % = DIVIDE ( [UBR], [Earned Revenue] )

Cumulative UBR =
CALCULATE ( [UBR], FILTER ( ALL ( Months ), Months[Month] <= MAX ( Months[Month] ) ) )

Overdue Amount = CALCULATE ( [Billed Revenue], invoices[payment_status] = "Overdue" )

Pending Amount = CALCULATE ( [Billed Revenue], invoices[payment_status] = "Pending" )

Completed Milestones = CALCULATE ( COUNTROWS ( milestones ), milestones[status] <> "Open" )

On-Time % =
DIVIDE ( CALCULATE ( COUNTROWS ( milestones ), milestones[status] = "On Time" ), [Completed Milestones] )

Open High Risks =
CALCULATE ( COUNTROWS ( raid_log ), raid_log[status] = "Open", raid_log[severity] = "High" )
```

Format the measures: select each `%` measure and click **%** in the ribbon, then set the revenue measures to **Currency ($)** with 0 decimals.

### Check your numbers

With no filters applied, put each measure on a **Card** visual and compare it with this table. These values match the SQL output, so if yours match too, your model is right.

| Measure | Expected value |
|---|---|
| Earned Revenue | $1,677,612 |
| Billed Revenue | $1,435,617 |
| UBR | $241,995 |
| UBR % | 14.4% |
| Utilization % | 89.5% |
| On-Time % | 38.2% |
| Overdue Amount | $115,270 |
| Open High Risks | 2 |

---

## Step 6: Build the 4 pages

### Page 1: Executive Overview
- **Slicers** (top): `projects[client_name]`, `projects[business_unit]`, `Months[Month]`
- **6 Cards**: Earned Revenue, Billed Revenue, UBR, Utilization %, On-Time %, Overdue Amount
- **Line chart**: X-axis `Months[Month]`, Y-axis `Earned Revenue` and `Billed Revenue`
- **Bar chart**: Y-axis `projects[project_name]`, X-axis `UBR`

### Page 2: Revenue & Unbilled Revenue
- **Column chart**: `Months[Month]` against `Cumulative UBR`
- **Table**: project_name, Earned Revenue, Billed Revenue, UBR, UBR %, Gross Margin %
  - Conditional formatting: UBR % → **Background color → Rules** → red if > 0.15
- **Donut chart**: Legend `invoices[payment_status]`, Values `Billed Revenue`
- **Bar chart**: `projects[client_name]` against Overdue Amount

### Page 3: Resources & Utilization
- **Bar chart**: `resources[role]` against Utilization %
- **Table**: resource_name, role, Total Hours, Billable Hours, Utilization %
  - Conditional formatting: Utilization % red if < 0.85
- **Slicer**: `resources[location]`
- **Card**: Count of resources (drag `resources[resource_id]` → Count (Distinct))

### Page 4: Delivery & Risks
- **Bar chart**: `projects[project_name]` against On-Time %
- **Table**: milestones with project_id, milestone_name, planned_date, actual_date, delay_days. Filter it to status = "Delayed" and sort by delay_days, largest first.
- **Matrix**: Rows `raid_log[category]`, Columns `raid_log[severity]`, Values Count of raid_id
- **Card**: Open High Risks

### Finishing touches (they make a big difference)
- Use one colour theme: **View → Themes**. Keep it to 2–3 colours.
- Add a title text box on every page.
- Align the visuals: select several, then **Format → Align**.
- Add page navigation buttons: **Insert → Buttons → Navigator → Page navigator**.

## Step 7: Save and take screenshots
1. Save the file as `PMO_Delivery_Analytics.pbix` in this `powerbi` folder.
2. Take a screenshot of each page (Windows: **Win + Shift + S**) and save them in the `images` folder as `page1_overview.png`, `page2_revenue.png`, `page3_resources.png` and `page4_delivery.png`.
