# FMCG Sales Analysis — MySQL Workbench SQL & Excel Dashboard

![MySQL](https://img.shields.io/badge/MySQL-Workbench-orange) ![Excel](https://img.shields.io/badge/Excel-Formula%20Dashboard-green) ![Dataset](https://img.shields.io/badge/Dataset-Kaggle%20BigMart%20(CC0)-brightgreen)

An end-to-end FMCG (fast-moving consumer goods) retail analysis using the BigMart Sales Data dataset on Kaggle (CC0 — see [Dataset Source](#dataset-source-live-website)). The workflow is **MySQL Workbench + Excel only**: create the schema, import the CSV into a staging table with the Table Data Import Wizard, clean it entirely in SQL, then run 16 analysis queries. A formula-based Excel dashboard (SUMIF/COUNTIF summaries — no PivotTables) is included as a companion cross-check.

> **New to Workbench?** Follow [`mysql_workbench/WORKBENCH_SETUP_GUIDE.md`](mysql_workbench/WORKBENCH_SETUP_GUIDE.md) step by step — it takes about 10 minutes end to end.

## Dataset Source (live website)

| | |
|---|---|
| **Dataset** | BigMart Sales Data — **Train.csv** (8,523 rows × 12 columns) |
| **Live source website** | [Kaggle — BigMart Sales Data](https://www.kaggle.com/datasets/brijbhushannanda1979/bigmart-sales-data) |
| **License** | CC0 Public Domain |
| **File in this repo** | `data/raw/bigmart_sales_train_raw.csv` (downloaded via a GitHub mirror of the Kaggle file, because Kaggle's direct download requires a login — the data is the published Kaggle Train.csv) |
| **Grain** | One row = one **item × outlet** combination (1,559 items × 10 outlets, 16 item categories) |
| **Money** | INR (₹). Total sales = **₹18,591,125** |


### Columns
`Item_Identifier`, `Item_Weight`, `Item_Fat_Content`, `Item_Visibility`, `Item_Type`, `Item_MRP`, `Outlet_Identifier`, `Outlet_Establishment_Year`, `Outlet_Size`, `Outlet_Location_Type`, `Outlet_Type`, `Item_Outlet_Sales`

⚠️ **What this dataset does NOT have:** no transaction date, no quantity, no cost/profit, no customer. So there is no time-series timeline and no margin analysis — sales value (`Item_Outlet_Sales`) mixes price × volume. See Limitations.

## Executive Summary

| KPI | Value |
|---|---:|
| Total Sales | **₹18,591,125 (₹1.86 crore)** |
| Avg Sales per Item-Outlet Row | ₹2,181 |
| Item-Outlet Rows | 8,523 |
| Distinct Items | 1,559 |
| Outlets | 10 |
| Item Categories | 16 |
| Avg MRP | ₹141 |

## Key Findings & Insights

### 1. Outlet format dominates everything
| Outlet Type | Outlets | Total Sales | Sales / Outlet | Avg Sales / Row |
|---|---:|---:|---:|---:|
| Supermarket Type3 | 1 | ₹3,453,926 | ₹3,453,926 | ₹3,694 |
| Supermarket Type1 | 6 | ₹12,917,342 | ₹2,152,890 | ₹2,316 |
| Supermarket Type2 | 1 | ₹1,851,823 | ₹1,851,823 | ₹1,995 |
| **Grocery Store** | **2** | **₹368,034** | **₹184,017** | **₹340** |

Grocery stores average **₹340 per row — roughly one-seventh to one-tenth of a supermarket**. Supermarket Type1 is 69.5% of total sales, but it also has 6 of the 10 outlets — always normalise **per outlet** before comparing formats (SQL Q4 does this).

![Avg sales by outlet type](images/avg_sales_by_outlet_type.png)

Top outlet: **OUT027** (Supermarket Type3, Tier 3, Medium, est. 1985) ₹3,453,926. Bottom: **OUT019** (Grocery, Tier 1, Small, est. 1985) ₹179,694 — same establishment year, 19× less sales. Format/assortment, not age, separates them. (Full 10-outlet table: SQL Q8 / `sql/results/by_outlet.csv`.)

### 2. Category totals are driven by assortment breadth, not per-row strength
| Category | Total Sales | Share | Rows | Avg / Row |
|---|---:|---:|---:|---:|
| Fruits and Vegetables | ₹2,820,060 | 15.2% | 1,232 | ₹2,289 |
| Snack Foods | ₹2,732,786 | 14.7% | 1,200 | ₹2,277 |
| Household | ₹2,055,494 | 11.1% | 910 | ₹2,259 |
| Frozen Foods | ₹1,825,735 | 9.8% | 856 | ₹2,133 |
| Dairy | ₹1,522,594 | 8.2% | 682 | ₹2,233 |

Per-row averages are tightly bunched (₹1,926–₹2,374 across all 16 categories), so the ranking mostly reflects **how many item-outlet rows each category has**. Seafood is last on total (₹148,868) only because it has 64 rows — its per-row average (₹2,326) is above average.

![Sales by item category](images/sales_by_item_type.png)

### 3. Higher MRP bands sell more per row (correlation +0.57)
| MRP Band | Rows | Avg MRP | Avg Sales / Row |
|---|---:|---:|---:|
| <₹75 | 1,395 | ₹50 | ₹749 |
| ₹75–125 | 2,376 | ₹102 | ₹1,580 |
| ₹125–175 | 2,047 | ₹152 | ₹2,345 |
| ₹175–225 | 1,682 | ₹194 | ₹3,043 |
| ₹225+ | 1,023 | ₹246 | ₹3,786 |

![Avg sales by price band](images/avg_sales_by_price_band.png)

Top-10 items by total sales are all premium-MRP items (₹225–₹263) carried by 6–9 outlets — e.g. **FDY55** (Fruits & Vegetables) ₹42,662 total.

### 4. Visibility vs sales: a confounding example — pooled −0.13, within-format ≈ 0

Pooled across all outlets, visibility and sales correlate at **−0.13**, and pooled visibility quintiles decline from ₹2,353/row (Q1) to ₹1,787/row (Q5). **That pooled pattern is an artifact of outlet format, not a shelf-space effect.** Grocery Stores have much higher average visibility (0.109 vs 0.063–0.066 for supermarkets) *and* far lower sales (₹340/row vs ₹1,995–₹3,694) — mixing the two format groups creates a negative pooled correlation *between* groups. **Within each outlet type the correlation is essentially zero:**

| Outlet Type | Rows | Mean Visibility | Mean Sales / Row | Within-Type Correlation |
|---|---:|---:|---:|---:|
| Grocery Store | 1,083 | 0.109 | ₹340 | +0.018 |
| Supermarket Type1 | 5,577 | 0.065 | ₹2,316 | −0.013 |
| Supermarket Type2 | 928 | 0.066 | ₹1,995 | +0.007 |
| Supermarket Type3 | 935 | 0.063 | ₹3,694 | −0.012 |
| **Pooled (all outlets)** | **8,523** | **0.070** | **₹2,181** | **−0.134** |

![Visibility correlation pooled vs within outlet type](images/visibility_correlation_by_outlet_type.png)

Within individual outlets the correlations are likewise scattered around zero (−0.05 to +0.04; SQL Q16). Conclusion: this observational dataset provides **no evidence that visibility raises or lowers sales either way** — a visibility effect is not identified once outlet format is accounted for. (Contrast MRP in §3: its correlation *survives* stratification at +0.59 to +0.74 within every outlet type.)

### 5. Fat content is a wash
Regular averages ₹2,225/row vs Low Fat ₹2,158 (+3%), while Low Fat is 64.7% of rows and 64.0% of sales. The label itself is not a sales lever in this data.

### 6. City tier: Tier 2 leads per outlet — with a big caveat
Sales per outlet: Tier 2 ₹2,157,438 (3 outlets) > Tier 3 ₹1,909,188 (4) > Tier 1 ₹1,494,020 (3). With only 3–4 outlets per tier and different format mixes (Tier 1 contains a Grocery Store), this is directional only — use the Outlet Type × Tier matrix (SQL Q7) for matched comparisons.

![Sales per outlet by location](images/sales_per_outlet_by_location.png)

Correlation summary (SQL Q11 pooled; Q15/Q16 within outlet type/outlet): **MRP ↔ Sales +0.57 pooled and +0.59…+0.74 within every outlet type (robust) · Visibility ↔ Sales −0.13 pooled but −0.01…+0.02 within outlet types (confounded by format, §4) · Weight ↔ Sales +0.01**.

## Business Recommendations
1. **Diagnose the grocery format before copying supermarket tactics** — average sales are ₹340/row in Grocery Stores vs ₹2,316–₹3,694/row in Supermarkets. The data doesn't show why the gap exists; check range, pack sizes and MRP architecture in OUT010/OUT019. Validate any "Type3 effect" (OUT027 is a single outlet) on more outlets before rollout.
2. **Protect premium distribution** — top items are ₹225+ MRP lines present in 6–9 outlets. But with no cost data, confirm margin before pushing premium mix.
3. **Make no shelf-space decision from the pooled visibility correlation** — it is confounded by outlet format (§4). If visibility spend is ever on the table, it needs a within-outlet test (matched items or a placement experiment); this observational dataset cannot identify the effect.
4. **Don't range-plan on fat-content labels** — per-row difference is ~3%.
5. **Fix data capture**: record `Outlet_Size` for OUT010/OUT017/OUT045, capture Item_Weight at source, and add transaction **date, quantity and cost** in future collection — without them, trends and profitability cannot be analysed.

## Data Quality Issues Found & Fixed in SQL (`02_import_and_clean_data.sql`)
| Issue | Rows affected | Fix |
|---|---:|---|
| `Item_Fat_Content` has 5 labels (`Low Fat, LF, low fat, Regular, reg`) | 545 non-canonical | `CASE` standardisation → 2 labels |
| `Item_Weight` missing | 1,463 (17.2%) | Same-item average weight; fallback same-category average (only 4 items missing everywhere) |
| `Item_Visibility` = 0 (impossible if stocked) | 526 | Treat as missing → same-category average of non-zero values |
| `Outlet_Size` missing | 2,410 (28.3%) — **all rows of 3 outlets** | Same-outlet value if known, else `'Unknown'` (not invented); exclude Unknown in size analysis |

QA checks in the SQL prove: 8,523 rows before **and** after cleaning, raw total = cleaned total = ₹18,591,125.41.

## Tools & Workflow (MySQL Workbench first)
1. **`01_create_database_and_tables.sql`** — database `fmcg_bigmart`, `sales_staging` (import target) + `sales_cleaned` (with generated columns `outlet_age_2013`, `price_band`).
2. **Import** `data/raw/bigmart_sales_train_raw.csv` into `sales_staging` via the **Table Data Import Wizard** (see guide).
3. **`02_import_and_clean_data.sql`** — QA counts + `INSERT … SELECT` cleaning into `sales_cleaned`.
4. **`03_analysis_queries.sql`** — Q1–Q16 (KPIs, category/fat/outlet/tier/size, per-outlet, price bands, pooled visibility quintiles with `NTILE`, Pearson correlations in pure SQL — pooled Q11 and within-outlet-type/outlet Q15/Q16, top items, age cohorts).
5. **`04_create_views.sql`** — reusable views for Excel/Power BI/Tableau.
6. **Excel companion** (`excel/FMCG_BigMart_Dashboard.xlsx`) — formula-based dashboard: live `SUMIF/COUNTIF` summary formulas + charts on the exported cleaned data (`Data_Cleaned` sheet = export of the MySQL `sales_cleaned` table).

## Repository Structure
```
fmcg-sales-analysis/
├── README.md
├── data/
│   ├── raw/bigmart_sales_train_raw.csv      ← Kaggle BigMart Train.csv (CC0)
│   └── processed/bigmart_sales_cleaned.csv  ← export of MySQL sales_cleaned table
├── mysql_workbench/
│   ├── 01_create_database_and_tables.sql
│   ├── 02_import_and_clean_data.sql
│   ├── 03_analysis_queries.sql              ← Q1–Q16
│   ├── 04_create_views.sql
│   └── WORKBENCH_SETUP_GUIDE.md             ← step-by-step Workbench walkthrough
├── excel/FMCG_BigMart_Dashboard.xlsx        ← formula-based Excel dashboard
├── sql/results/*.csv                        ← exported MySQL query results
└── images/*.png                             ← charts for this README
```

## How to Run
**MySQL Workbench:** follow `mysql_workbench/WORKBENCH_SETUP_GUIDE.md` — run `01` → import CSV into `sales_staging` with the Table Data Import Wizard → run `02` (cleaning) → run `03` (Q1–Q16) / `04` (views).

**Excel:** open `excel/FMCG_BigMart_Dashboard.xlsx` → Dashboard sheet (all values are formulas on the exported `Data_Cleaned` sheet).

## Limitations
- **No date column** → no trends, seasonality or timeline; `outlet_age_2013` assumes sales collected in 2013 (dataset collection year) and establishment year only.
- **No quantity or cost** → `Item_Outlet_Sales` mixes price and volume; revenue ≠ profit, and no margin analysis is possible.
- **Only 10 outlets** (1× Type2, 1× Type3): format effects are confounded with individual outlets — treat Type2/Type3 and tier comparisons as single-outlet observations.
- `Item_Fat_Content` is recorded even for non-food (Household, Health & Hygiene), so fat splits are noisy outside food categories.
- Pooled correlations are observational and can be confounded: visibility −0.13 pooled becomes ≈0 within outlet types (§4), while MRP +0.57 remains +0.59…+0.74 within types (and is partly mechanical — sales values embed price, and there is no quantity field). Do not read any of them causally without a design that isolates the effect.

---
*Source: Kaggle BigMart Sales Data (CC0) — https://www.kaggle.com/datasets/brijbhushannanda1979/bigmart-sales-data · Total cross-checked: raw CSV = SQL cleaned = Excel = ₹18,591,125.41*
