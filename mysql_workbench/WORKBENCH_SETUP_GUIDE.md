# MySQL Workbench Setup Guide — FMCG BigMart Project

Follow these steps in order. You need **MySQL Workbench** (with a running
MySQL server connection — e.g. the local connection created during the
MySQL installer, or MySQL Shell / a cloud instance). All SQL is MySQL 8
compatible.

## Step 1 — Create the database & tables (2 minutes)
1. Open MySQL Workbench and connect to your local MySQL server.
2. Open `01_create_database_and_tables.sql` (File → Open SQL Script).
3. Click the **⚡ Execute** button (or `Ctrl+Shift+Enter`) to run the whole script.
4. Refresh the schema list (right-click the schema → *Refresh*). You should
   see schema **`fmcg_bigmart`** with tables `sales_staging` and `sales_cleaned` (both empty).

## Step 2 — Import the CSV into staging (5 minutes)
1. In the Navigator, expand **`fmcg_bigmart`** → right-click **`sales_staging`**
   → **Table Data Import Wizard**.
2. Choose the file **`data/raw/bigmart_sales_train_raw.csv`** from this repo.
   - File type: CSV · Encoding: **utf-8**
   - Tick **“First row contains column names”** if shown.
3. Destination: **Import into existing table** → `sales_staging`.
4. Column mapping: every CSV column maps to the same-named staging column
   (they are identical by design) → **Next**.
5. Click **Start Import**. Expected result: **8,523 rows imported**.
6. Click **Finish**, then refresh the schema and open `sales_staging`
   (right-click → *Select Rows – Limit 1000*) to eyeball the data.

> Troubleshooting: if the wizard imports blank `Item_Weight` cells as `0`
> instead of `NULL`, don't worry — the cleaning SQL treats `0` as missing
> too (`NULLIF(...,0)`). If text looks garbled, re-import with utf-8 encoding.

## Step 3 — Clean the data in SQL (3 minutes)
1. Open `02_import_and_clean_data.sql` and **Execute** it.
2. Check the QA outputs printed in the result grid:
   - Before: rows = **8,523** · missing weight = **1,463** · missing outlet size = **2,410** · zero visibility = **526** · fat labels = **5**
   - After: rows = **8,523** · missing weight = **0** · zero visibility = **0** · fat labels = **2** · outlet size `Unknown` = **2,410** (3 outlets never recorded a size — kept as `Unknown`, not invented)
   - Raw vs cleaned total sales must both be **₹18,591,125.41**
3. `sales_cleaned` now holds the analysis-ready table, including two
   MySQL **generated columns**: `outlet_age_2013` and `price_band`.

## Step 4 — Run the analysis queries
1. Open `03_analysis_queries.sql`.
2. Run **one query at a time**: click inside a query → **⚡ Execute**
   (runs the selected statement), or select the query text and press `Ctrl+Shift+Enter`.
3. Queries Q1–Q16 answer: KPIs, category/fat/outlet/category-tier/size
   performance, per-outlet table, price bands, visibility quintiles,
   SQL-computed correlations, top items, outlet-age cohorts.
4. *(Optional)* Run `04_create_views.sql` to create views
   (`vw_category_performance`, `vw_outlet_performance`,
   `vw_price_band_performance`) you can connect Excel/Power BI/Tableau to.

## Step 5 — Export results (optional, for Excel / GitHub)
1. Run a query from `03_...sql`, then right-click its result grid →
   **Export to CSV** (or use the small export icon below the grid).
2. The repo already contains exports of every query in `sql/results/`
   (exported from the MySQL query results).

## What to screenshot / keep for your portfolio
- The Step-3 QA outputs (before/after) — proof of cleaning.
- Q2 (category sales), Q4 (outlet type normalised per outlet),
  Q9 (price bands), Q11 (correlations) result grids.
- The `sales_cleaned` table design showing generated columns.
