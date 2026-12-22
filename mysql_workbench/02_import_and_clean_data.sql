-- =====================================================================
-- FMCG (BigMart) — Step 2: Import in Workbench + Clean data in SQL
-- =====================================================================
-- IMPORT (do this in the Workbench GUI, BEFORE running the SQL below):
--   1. In the left Navigator, right-click your connection -> the schema
--      "fmcg_bigmart" (created by 01_...) should be visible/loaded.
--   2. Right-click table `sales_staging` -> "Table Data Import Wizard".
--   3. Choose file:  data/raw/bigmart_sales_train_raw.csv
--      - Encoding: utf-8    - File type: CSV
--      - Check "First row contains column names" if prompted.
--   4. Destination: "Import into existing table" = sales_staging.
--      Map each CSV column to the same-named staging column (the names
--      match exactly, so this is 1-to-1).
--   5. Run the wizard. You should import 8,523 rows.
--   6. Refresh the schema (right-click schema -> Refresh).
--
-- Alternative (only if secure_file_priv allows it) — edit the path then run:
--   LOAD DATA INFILE 'C:/fm...'
--   actually: LOAD DATA LOCAL INFILE '<path>/bigmart_sales_train_raw.csv'
--   INTO TABLE sales_staging
--   FIELDS TERMINATED BY ',' ENCLOSED BY '"'
--   LINES TERMINATED BY '\n' IGNORE 1 LINES;
--
-- CLEANING RULES (real issues found in the raw Kaggle file):
--   1. Item_Fat_Content has 5 labels for 2 categories
--      ('Low Fat','LF','low fat','Regular','reg') -> standardise to 2.
--   2. Item_Weight missing on 1,463 rows (17.2%)
--      -> fill with the SAME item's average weight (each item has one
--         true weight across outlets), fallback: same Item_Type average.
--         Only 4 items are missing everywhere, so the fallback is tiny.
--   3. Item_Visibility = 0 on 526 rows (impossible for a stocked item)
--      -> treat as missing, fill with same Item_Type average (non-zero).
--   4. Outlet_Size missing on 2,410 rows (28.3%) — in fact missing for
--      ALL rows of 3 outlets (OUT010, OUT017, OUT045), so it cannot be
--      recovered from the same outlet -> keep as 'Unknown' (do NOT invent
--      a size) and exclude 'Unknown' when analysing outlet size.
-- =====================================================================

USE fmcg_bigmart;

-- ---------- QA BEFORE cleaning (expected values in comments) ----------
SELECT COUNT(*)                                              AS staging_rows          -- 8523
FROM sales_staging;

SELECT COUNT(*)                                              AS missing_item_weight,   -- 1463
       SUM(CASE WHEN `Outlet_Size` IS NULL OR TRIM(`Outlet_Size`) = ''
                THEN 1 ELSE 0 END)                          AS missing_outlet_size,   -- 2410
       SUM(CASE WHEN `Item_Visibility` = 0 THEN 1 ELSE 0 END) AS zero_visibility      -- 526
FROM sales_staging;

SELECT `Item_Fat_Content`, COUNT(*) AS rows_per_label                              -- 5 labels
FROM sales_staging
GROUP BY `Item_Fat_Content`
ORDER BY rows_per_label DESC;

-- ---------- Build the cleaned table (idempotent) ----------
DELETE FROM sales_cleaned;

INSERT INTO sales_cleaned (
    item_identifier, item_weight, item_fat_content, item_visibility,
    item_type, item_mrp, outlet_identifier, outlet_establishment_year,
    outlet_size, outlet_location_type, outlet_type, item_outlet_sales
)
SELECT
    s.`Item_Identifier`,
    -- Item_Weight: same-item average, else same-category average
    COALESCE(
        NULLIF(s.`Item_Weight`, 0),  -- NULLIF guards wizards that import blanks as 0
        (SELECT AVG(s2.`Item_Weight`) FROM sales_staging s2
          WHERE s2.`Item_Identifier` = s.`Item_Identifier` AND s2.`Item_Weight` > 0),
        (SELECT AVG(s3.`Item_Weight`) FROM sales_staging s3
          WHERE s3.`Item_Type` = s.`Item_Type` AND s3.`Item_Weight` > 0)
    ),
    -- Item_Fat_Content: standardise 5 labels -> 2
    CASE LOWER(TRIM(s.`Item_Fat_Content`))
        WHEN 'lf'       THEN 'Low Fat'
        WHEN 'low fat'  THEN 'Low Fat'
        WHEN 'lowfat'   THEN 'Low Fat'
        WHEN 'reg'      THEN 'Regular'
        WHEN 'regular'  THEN 'Regular'
        ELSE TRIM(s.`Item_Fat_Content`)
    END,
    -- Item_Visibility: 0 -> same-category average of non-zero values
    CASE WHEN s.`Item_Visibility` = 0 OR s.`Item_Visibility` IS NULL
         THEN (SELECT AVG(s4.`Item_Visibility`) FROM sales_staging s4
                WHERE s4.`Item_Type` = s.`Item_Type` AND s4.`Item_Visibility` > 0)
         ELSE s.`Item_Visibility`
    END,
    TRIM(s.`Item_Type`),
    s.`Item_MRP`,
    s.`Outlet_Identifier`,
    s.`Outlet_Establishment_Year`,
    -- Outlet_Size: same outlet's known size if any, else 'Unknown'
    COALESCE(
        NULLIF(TRIM(s.`Outlet_Size`), ''),
        (SELECT s5.`Outlet_Size` FROM sales_staging s5
          WHERE s5.`Outlet_Identifier` = s.`Outlet_Identifier`
            AND s5.`Outlet_Size` IS NOT NULL AND TRIM(s5.`Outlet_Size`) <> ''
          LIMIT 1),
        'Unknown'
    ),
    s.`Outlet_Location_Type`,
    s.`Outlet_Type`,
    s.`Item_Outlet_Sales`
FROM sales_staging s;

-- ---------- QA AFTER cleaning ----------
SELECT COUNT(*) AS cleaned_rows,                                   -- 8523
       SUM(item_weight IS NULL)        AS missing_weight_after,    -- 0
       SUM(item_visibility = 0)        AS zero_visibility_after,   -- 0
       COUNT(DISTINCT item_fat_content) AS fat_labels_after,       -- 2
       SUM(outlet_size = 'Unknown')    AS unknown_outlet_size      -- 2410
FROM sales_cleaned;

SELECT item_fat_content, COUNT(*) AS rows_after
FROM sales_cleaned
GROUP BY item_fat_content;

-- Sanity: cleaned total sales must match the raw total (₹18,591,125.41)
SELECT ROUND(SUM(`Item_Outlet_Sales`), 2) AS raw_total_sales   FROM sales_staging
UNION ALL
SELECT ROUND(SUM(item_outlet_sales), 2)  AS cleaned_total_sales FROM sales_cleaned;
