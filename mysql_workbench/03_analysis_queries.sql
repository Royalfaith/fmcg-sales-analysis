-- =====================================================================
-- FMCG (BigMart) Sales Analysis — MySQL 8 / Workbench queries
-- Run after: 01_create_database_and_tables.sql
--             02_import_and_clean_data.sql   (import + cleaning)
-- Notes: Money is in INR (₹). No date / quantity / profit columns exist
-- in this dataset — every row is one item sold at one outlet, and
-- Item_Outlet_Sales is the revenue for that item-outlet combination.
-- =====================================================================

USE fmcg_bigmart;

-- Q1. KPI overview
SELECT
    COUNT(*)                                  AS item_outlet_rows,
    COUNT(DISTINCT item_identifier)           AS distinct_items,
    COUNT(DISTINCT outlet_identifier)         AS distinct_outlets,
    COUNT(DISTINCT item_type)                 AS item_categories,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales_inr,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp,
    ROUND(MIN(item_mrp), 2)                   AS min_mrp,
    ROUND(MAX(item_mrp), 2)                   AS max_mrp
FROM sales_cleaned;

-- Q2. Sales by item category (Item_Type)
SELECT
    item_type,
    COUNT(*)                                  AS rows_n,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(100.0 * SUM(item_outlet_sales) /
          (SELECT SUM(item_outlet_sales) FROM sales_cleaned), 2) AS share_pct,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY item_type
ORDER BY total_sales DESC;

-- Q3. Low Fat vs Regular (after standardisation)
SELECT
    item_fat_content,
    COUNT(*)                                  AS rows_n,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM sales_cleaned), 1) AS share_of_rows_pct,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY item_fat_content
ORDER BY avg_sales_per_row DESC;

-- Q4. Sales by outlet type — total AND per-outlet (normalised!)
--     Supermarket Type1 has 6 of the 10 outlets, so totals alone mislead.
SELECT
    outlet_type,
    COUNT(DISTINCT outlet_identifier)         AS outlets_n,
    COUNT(*)                                  AS rows_n,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(SUM(item_outlet_sales) / COUNT(DISTINCT outlet_identifier), 2) AS sales_per_outlet,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY outlet_type
ORDER BY sales_per_outlet DESC;

-- Q5. Sales by city tier (Outlet_Location_Type), per outlet
SELECT
    outlet_location_type,
    COUNT(DISTINCT outlet_identifier)         AS outlets_n,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(SUM(item_outlet_sales) / COUNT(DISTINCT outlet_identifier), 2) AS sales_per_outlet,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY outlet_location_type
ORDER BY sales_per_outlet DESC;

-- Q6. Sales by outlet size ('Unknown' = 3 outlets with no size recorded)
SELECT
    outlet_size,
    COUNT(DISTINCT outlet_identifier)         AS outlets_n,
    COUNT(*)                                  AS rows_n,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY outlet_size
ORDER BY avg_sales_per_row DESC;

-- Q7. Outlet type x city tier (where is the format effect strongest?)
SELECT
    outlet_type,
    outlet_location_type,
    COUNT(DISTINCT outlet_identifier)         AS outlets_n,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales
FROM sales_cleaned
GROUP BY outlet_type, outlet_location_type
ORDER BY avg_sales_per_row DESC;

-- Q8. Performance of each of the 10 outlets
SELECT
    outlet_identifier,
    outlet_type,
    outlet_location_type,
    outlet_size,
    outlet_establishment_year,
    outlet_age_2013,
    COUNT(*)                                  AS item_rows,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp
FROM sales_cleaned
GROUP BY outlet_identifier, outlet_type, outlet_location_type, outlet_size,
         outlet_establishment_year, outlet_age_2013
ORDER BY total_sales DESC;

-- Q9. Price-band performance (price_band is a GENERATED column)
SELECT
    price_band,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales
FROM sales_cleaned
GROUP BY price_band
ORDER BY CASE price_band
    WHEN '<75' THEN 1 WHEN '75-125' THEN 2 WHEN '125-175' THEN 3
    WHEN '175-225' THEN 4 ELSE 5 END;

-- Q10. POOLED shelf-visibility quintiles vs sales — handle with care!
--      Pooled across outlet types this looks negative (highest quintile
--      sells least), but that is confounding by outlet format: Grocery
--      Stores have higher visibility and far lower sales. The within-
--      outlet-type correlations (Q15/Q16) are ~0. See README section 4.
WITH ranked AS (
    SELECT item_outlet_sales,
           NTILE(5) OVER (ORDER BY item_visibility) AS vis_quintile
    FROM sales_cleaned
)
SELECT
    vis_quintile,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales
FROM ranked
GROUP BY vis_quintile
ORDER BY vis_quintile;

-- Q11. Pearson correlations with sales (computed in pure SQL)
WITH stats AS (
    SELECT COUNT(*)                                   AS n,
           SUM(item_mrp)                              AS sx_mrp,
           SUM(item_visibility)                       AS sx_vis,
           SUM(item_weight)                           AS sx_wt,
           SUM(item_outlet_sales)                     AS sy,
           SUM(item_mrp * item_outlet_sales)          AS sxy_mrp,
           SUM(item_visibility * item_outlet_sales)   AS sxy_vis,
           SUM(item_weight * item_outlet_sales)       AS sxy_wt,
           SUM(item_mrp * item_mrp)                   AS sxx_mrp,
           SUM(item_visibility * item_visibility)     AS sxx_vis,
           SUM(item_weight * item_weight)             AS sxx_wt,
           SUM(item_outlet_sales * item_outlet_sales) AS syy
    FROM sales_cleaned
)
SELECT
    ROUND((n*sxy_mrp - sx_mrp*sy) /
          SQRT((n*sxx_mrp - sx_mrp*sx_mrp) * (n*syy - sy*sy)), 3) AS corr_mrp_sales,
    ROUND((n*sxy_vis - sx_vis*sy) /
          SQRT((n*sxx_vis - sx_vis*sx_vis) * (n*syy - sy*sy)), 3) AS corr_visibility_sales,
    ROUND((n*sxy_wt - sx_wt*sy) /
          SQRT((n*sxx_wt - sx_wt*sx_wt) * (n*syy - sy*sy)), 3)    AS corr_weight_sales
FROM stats;

-- Q12. Top 10 items by total sales across outlets
SELECT
    item_identifier,
    item_type,
    item_fat_content,
    COUNT(*)                                  AS outlets_carrying,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_outlet
FROM sales_cleaned
GROUP BY item_identifier, item_type, item_fat_content
ORDER BY total_sales DESC
LIMIT 10;

-- Q13. Outlet-age cohorts (age in 2013 = dataset collection year)
SELECT
    CASE WHEN outlet_age_2013 <= 10 THEN '0-10 yrs'
         WHEN outlet_age_2013 <= 20 THEN '11-20 yrs'
         ELSE '21+ yrs' END                   AS age_cohort,
    COUNT(DISTINCT outlet_identifier)         AS outlets_n,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY age_cohort
ORDER BY age_cohort;

-- Q14. Average visibility & sales by category
--      (descriptive only — pooled across outlet types, so confounded
--       by format; see Q15/Q16 before any shelf-space conclusion)
SELECT
    item_type,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_visibility), 4)            AS avg_visibility,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY item_type
ORDER BY avg_visibility DESC;

-- Q15. Visibility-sales correlation WITHIN each outlet type (the confounding check)
--      Pooled r = -0.13 (Q11), but within every outlet type r is ~0: the pooled
--      pattern is driven by Grocery Stores (high visibility, low sales), not by
--      visibility itself. Contrast MRP, whose correlation survives stratification.
SELECT
    outlet_type,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_visibility), 4)            AS mean_visibility,
    ROUND(AVG(item_outlet_sales), 0)          AS mean_sales_per_row,
    ROUND((COUNT(*) * SUM(item_visibility * item_outlet_sales)
           - SUM(item_visibility) * SUM(item_outlet_sales)) /
          SQRT((COUNT(*) * SUM(item_visibility * item_visibility)
           - SUM(item_visibility) * SUM(item_visibility))
           * (COUNT(*) * SUM(item_outlet_sales * item_outlet_sales)
           - SUM(item_outlet_sales) * SUM(item_outlet_sales))), 3)
                                            AS corr_visibility_sales
FROM sales_cleaned
GROUP BY outlet_type
ORDER BY corr_visibility_sales;

-- Q16. Same check within each individual outlet (10 rows, all ~0)
SELECT
    outlet_identifier,
    outlet_type,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_visibility), 4)            AS mean_visibility,
    ROUND(AVG(item_outlet_sales), 0)          AS mean_sales_per_row,
    ROUND((COUNT(*) * SUM(item_visibility * item_outlet_sales)
           - SUM(item_visibility) * SUM(item_outlet_sales)) /
          SQRT((COUNT(*) * SUM(item_visibility * item_visibility)
           - SUM(item_visibility) * SUM(item_visibility))
           * (COUNT(*) * SUM(item_outlet_sales * item_outlet_sales)
           - SUM(item_outlet_sales) * SUM(item_outlet_sales))), 3)
                                            AS corr_visibility_sales
FROM sales_cleaned
GROUP BY outlet_identifier, outlet_type
ORDER BY corr_visibility_sales;
