# START HERE: Step-by-step guide (beginner friendly)

There are 5 parts. Do them in order. Each part ends with a ✅ check so you know it worked.

| Part | What you do | Time |
|---|---|---|
| 1 | Run the SQL in MySQL | 1 hour |
| 2 | Build the Power BI dashboard | 3–4 hours |
| 3 | Upload everything to GitHub | 30 min |
| 4 | Add the project to your resume and LinkedIn | 20 min |
| 5 | Prepare to talk about it in interviews | 30 min |

---

## PART 1: Run the SQL (MySQL Workbench)

**1. Install MySQL**
- Go to dev.mysql.com/downloads/installer and download **MySQL Installer for Windows**.
- Choose **Custom** setup and select **MySQL Server 8** and **MySQL Workbench**.
- Set a root password and write it down.

**2. Open Workbench** and click the **Local instance** connection. Enter your password.

**3. Run the files in order**
- Click **File → Open SQL Script** and open `sql/01_create_tables.sql`.
- Click the ⚡ (lightning bolt) to run the whole file.
- Repeat for `02_insert_data.sql`, `03_data_quality_checks.sql`, `04_business_analysis.sql` and `05_views_for_powerbi.sql`.

**4. Run one query at a time.** In `04_business_analysis.sql`, click inside one query and press **Ctrl + Enter**. Its result appears at the bottom. Do this for all 10 questions and read every result. You need to understand them for interviews.

✅ **Check:** Q1 should show `earned_revenue_usd = 1677612` and `billed_revenue_usd = 1435617`.

> 💡 If you see "Error Code: 1046 No database selected", run `USE pmo_analytics;` first.

---

## PART 2: Build the Power BI dashboard

Follow `powerbi/POWER_BI_BUILD_GUIDE.md`. It covers every click: loading the CSVs, cleaning, relationships, 15 DAX measures and 4 pages.

✅ **Check:** Your cards should match the "Check your numbers" table in that guide.

Save the file as `powerbi/PMO_Delivery_Analytics.pbix`. Take 4 screenshots and save them in the `images` folder with these exact names:
`page1_overview.png`, `page2_revenue.png`, `page3_resources.png`, `page4_delivery.png`

(The README already points to these names, so the pictures will show up on GitHub automatically.)

---

## PART 3: Put it on GitHub (no coding needed)

**1. Create an account** at github.com. Use a professional username, such as `meenakshi-pathak`. It will appear on your resume.

**2. Create the repository**
- Click the **+** (top right) → **New repository**.
- Repository name: `pmo-delivery-analytics`
- Description: `SQL + Power BI project analysing project delivery, utilization, revenue and Unbilled Revenue (UBR)`
- Select **Public**.
- Do **not** tick "Add a README" (you already have one).
- Click **Create repository**.

**3. Upload the files**
- On the new page, click the link **"uploading an existing file"**.
- Open the `pmo-delivery-analytics` folder on your computer, select **everything inside it** (README.md, and the data, sql, powerbi, docs and images folders) and drag it all into the browser. Folders upload fine when you drag them in Chrome or Edge.
- At the bottom, type the message `Initial upload: SQL scripts, data, Power BI dashboard` and click **Commit changes**.

✅ **Check:** Open your repository page. The README should show with your 4 dashboard screenshots.

**4. Polish your profile (10 minutes, worth it)**
- On the repository page, click ⚙️ next to **About** and add these topics: `sql`, `mysql`, `power-bi`, `dax`, `data-analytics`, `pmo`, `dashboard`.
- Go to your GitHub profile → **Customize your pins** → pin this repository.
- Add a profile photo and a one-line bio: `PMO & Data Analyst | SQL · Power BI · Excel`.

**5. To update a file later:** open the file on GitHub → click ✏️ (edit) → make the change → **Commit changes**. To add a new file, click **Add file → Upload files**.

---

## PART 4: Add it to your resume

See `docs/resume_section.md` for the exact text to copy.

Where to put it on your current resume:
1. **Header line:** add your GitHub link after your LinkedIn: `linkedin.com/in/meenakshi-pathak-507a11233 | github.com/<your-username>`
2. **New "PROJECTS" section:** place it between *Professional Experience* and *Education*.
3. **Keep it to one page:** to make room, cut the summary to 2 lines and remove the last MyGate bullet (society onboarding).

**LinkedIn:**
- Go to **Profile → Add section → Projects**. Add the project title, a 2-line description and the GitHub link.
- Write a short post with your Page 1 screenshot. Mention 2 insights and what you learned, and add #PowerBI #SQL #DataAnalytics.

---

## PART 5: Be ready to explain it

**Your 60-second pitch:**
> "I built an end-to-end PMO analytics project based on the kind of reporting I do at work. I designed a 6-table MySQL database covering projects, resources, timesheets, milestones, invoices and a RAID log. I wrote data-quality checks that caught duplicate and invalid timesheets, then answered 10 business questions with SQL using CTEs and window functions. Then I built a 4-page Power BI dashboard with DAX measures for earned vs billed revenue, UBR, utilization and on-time delivery. The main finding was that 14% of earned revenue was unbilled, and half of that came from the last two months. That points to a billing backlog, which is exactly what I track in my UBR reconciliation work."

**Questions you may be asked (practise answering these):**
1. *What is the difference between RANK, DENSE_RANK and ROW_NUMBER?* With ties, RANK skips numbers (1,1,3), DENSE_RANK doesn't (1,1,2) and ROW_NUMBER is always unique (1,2,3).
2. *Why use a CTE?* It breaks a long query into named, readable steps, as in Q3 and Q4.
3. *What does LAG do?* It reads the value from the previous row. It's used for month-on-month growth in Q4.
4. *WHERE vs HAVING?* WHERE filters rows before grouping. HAVING filters groups after GROUP BY.
5. *Why SUMX instead of SUM in Power BI?* Revenue needs hours × rate calculated **row by row** first, and SUMX does that.
6. *What does CALCULATE do?* It changes the filter context, for example counting only "Overdue" invoices.
7. *How did you handle bad data?* Name the 3 checks (nulls, negatives, duplicates) and the ROW_NUMBER de-duplication.
8. *Is this real company data?* No. Say it's synthetic data modelled on real PMO reporting problems. Never present it as client data.
