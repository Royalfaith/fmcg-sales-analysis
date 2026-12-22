-- =====================================================================
-- FMCG (BigMart) Sales Analysis — MySQL Workbench
-- Step 1: Create database + staging/cleaned tables
-- Run this whole script first in MySQL Workbench (SQL Editor).
-- Source dataset (live): Kaggle "BigMart Sales Data" (CC0 Public Domain)
--   https://www.kaggle.com/datasets/brijbhushannanda1979/bigmart-sales-data
-- Train.csv = 8,523 rows x 12 columns. A mirror copy is committed at
--   data/raw/bigmart_sales_train_raw.csv  (Kaggle download needs a login,
--   so the GitHub mirror is used for direct download; data is identical.)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS fmcg_bigmart
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE fmcg_bigmart;

-- ---------------------------------------------------------------------
-- Staging table: column names match the CSV headers EXACTLY so the
-- Workbench Table Data Import Wizard maps them 1-to-1 (Step 2).
-- All columns are nullable because the raw data has missing values.
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS sales_staging;
CREATE TABLE sales_staging (
    `Item_Identifier`           VARCHAR(20)  NULL,
    `Item_Weight`               DECIMAL(8,3) NULL,
    `Item_Fat_Content`          VARCHAR(20)  NULL,
    `Item_Visibility`           DECIMAL(10,6) NULL,
    `Item_Type`                 VARCHAR(50)  NULL,
    `Item_MRP`                  DECIMAL(12,4) NULL,
    `Outlet_Identifier`         VARCHAR(20)  NULL,
    `Outlet_Establishment_Year` INT          NULL,
    `Outlet_Size`               VARCHAR(20)  NULL,
    `Outlet_Location_Type`      VARCHAR(20)  NULL,
    `Outlet_Type`               VARCHAR(30)  NULL,
    `Item_Outlet_Sales`         DECIMAL(14,4) NULL
);

-- ---------------------------------------------------------------------
-- Cleaned table: snake_case names, populated by 02_import_and_clean_data.sql
-- outlet_age_2013 and price_band are GENERATED columns (computed by MySQL).
--   outlet_age_2013: dataset sales were collected in 2013, so
--                    age = 2013 - outlet_establishment_year.
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS sales_cleaned;
CREATE TABLE sales_cleaned (
    item_identifier           VARCHAR(20)   NOT NULL,
    item_weight               DECIMAL(8,3)  NULL,
    item_fat_content          VARCHAR(20)   NOT NULL,
    item_visibility           DECIMAL(10,6) NOT NULL,
    item_type                 VARCHAR(50)   NOT NULL,
    item_mrp                  DECIMAL(12,4) NOT NULL,
    outlet_identifier         VARCHAR(20)   NOT NULL,
    outlet_establishment_year INT           NOT NULL,
    outlet_size               VARCHAR(20)   NOT NULL,
    outlet_location_type      VARCHAR(20)   NOT NULL,
    outlet_type               VARCHAR(30)   NOT NULL,
    item_outlet_sales         DECIMAL(14,4) NOT NULL,
    outlet_age_2013           INT GENERATED ALWAYS AS
                              (2013 - outlet_establishment_year) STORED,
    price_band                VARCHAR(20) GENERATED ALWAYS AS (
                              CASE
                                WHEN item_mrp < 75  THEN '<75'
                                WHEN item_mrp < 125 THEN '75-125'
                                WHEN item_mrp < 175 THEN '125-175'
                                WHEN item_mrp < 225 THEN '175-225'
                                ELSE '225+'
                              END) STORED,
    INDEX idx_item_type (item_type),
    INDEX idx_outlet (outlet_identifier),
    INDEX idx_outlet_type (outlet_type),
    INDEX idx_fat (item_fat_content)
);

-- Verify:
SHOW TABLES;
SELECT COUNT(*) AS staging_rows_should_be_0_before_import FROM sales_staging;
