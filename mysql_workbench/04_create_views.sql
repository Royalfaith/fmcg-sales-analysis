-- =====================================================================
-- FMCG (BigMart) — Step 4 (optional): reusable views for dashboards
-- Run after 02_import_and_clean_data.sql. Views recalc live from
-- sales_cleaned, so use them as the source for Excel/Power BI/Tableau.
-- =====================================================================

USE fmcg_bigmart;

DROP VIEW IF EXISTS vw_category_performance;
CREATE VIEW vw_category_performance AS
SELECT
    item_type,
    COUNT(*)                                  AS rows_n,
    COUNT(DISTINCT item_identifier)           AS distinct_items,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp,
    ROUND(AVG(item_visibility), 4)            AS avg_visibility
FROM sales_cleaned
GROUP BY item_type;

DROP VIEW IF EXISTS vw_outlet_performance;
CREATE VIEW vw_outlet_performance AS
SELECT
    outlet_identifier,
    outlet_type,
    outlet_location_type,
    outlet_size,
    outlet_establishment_year,
    outlet_age_2013,
    COUNT(*)                                  AS item_rows,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row
FROM sales_cleaned
GROUP BY outlet_identifier, outlet_type, outlet_location_type, outlet_size,
         outlet_establishment_year, outlet_age_2013;

DROP VIEW IF EXISTS vw_price_band_performance;
CREATE VIEW vw_price_band_performance AS
SELECT
    price_band,
    COUNT(*)                                  AS rows_n,
    ROUND(AVG(item_mrp), 2)                   AS avg_mrp,
    ROUND(AVG(item_outlet_sales), 2)          AS avg_sales_per_row,
    ROUND(SUM(item_outlet_sales), 2)          AS total_sales
FROM sales_cleaned
GROUP BY price_band;

-- check the views
SELECT * FROM vw_category_performance ORDER BY total_sales DESC;
SELECT * FROM vw_outlet_performance   ORDER BY total_sales DESC;
