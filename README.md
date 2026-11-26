# End-to-End Retail Data Pipeline: Python, MySQL & Power BI

An end-to-end data pipeline and analytics project built on the **Olist Brazilian E-Commerce** dataset (~100K orders, 9 relational tables, 2016–2018). Raw CSVs are cleaned in Python, loaded into a normalized MySQL database via SQLAlchemy, analyzed with SQL, and visualized in a 3-page Power BI dashboard.

This project was built specifically to demonstrate skills a single-table project can't: relational schema design, handling data at scale, debugging real foreign-key/data-integrity issues, and DAX-to-SQL consistency.

---

## Tech Stack

- **Python** (pandas): data cleaning and transformation
- **MySQL**: relational database, schema design with primary/foreign keys
- **SQLAlchemy**: Python-to-MySQL data loading
- **SQL**: CTEs, window functions, joins, subqueries, CASE-based segmentation
- **Power BI**: data modeling, DAX measures, interactive dashboard

---

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) - 9 CSV files covering customers, orders, order items, payments, reviews, products, sellers, geolocation, and product category translations.

---

## Pipeline Overview

Raw CSVs (9 files) - >
Python (pandas) - cleaning & transformation - >
MySQL - normalized relational schema (SQLAlchemy load) - >
SQL - analysis queries (growth trends, joins, segmentation) - >
Power BI - data model, DAX measures, 3-page dashboard


### 1. Data Cleaning (Python)
- Loaded all 9 CSVs into pandas DataFrames and inspected shape, dtypes, and null counts for each
- **Geolocation**: aggregated from 1,000,163 rows (many duplicate points per zip code) down to 19,015 rows - one row per zip prefix, using average latitude/longitude
- **Datetime conversion**: converted all timestamp columns (order dates, review dates, shipping dates) from text to proper datetime type
- **Products**: filled ~610 rows with missing category as `"unknown"` (kept, not dropped, to preserve referential integrity with `order_items`); dropped 2 rows missing all dimension data
- **Category translation**: patched 3 category values referenced by `products` but missing from the original translation table (`unknown`, `pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`) - a known gap in the source data, not a cleaning error

### 2. Schema Design & Loading (MySQL + SQLAlchemy)
- Designed a normalized relational schema with proper primary and foreign keys across all 9 tables (composite keys used for `order_items`, `payments`, and `reviews`, since a single order can have multiple items, payments, or review submissions)
- Loaded cleaned DataFrames into MySQL via SQLAlchemy, in dependency order (parent tables before child tables)
- Resolved two real foreign-key integrity issues during loading: 3 unmapped product categories, and 2 `order_items` rows referencing product IDs missing from `products` - both fixed by adding minimal placeholder rows rather than dropping valid transaction data
- Verified all 9 table row counts in MySQL match the cleaned Python data exactly

### 3. SQL Analysis
Four analyses, each demonstrating a different SQL technique:

| Analysis | Technique | Key Finding |
|---|---|---|
| Month-over-month order growth | CTE + `LAG()` window function | Identified and filtered out a pre-launch pilot period and an incomplete final month before treating growth rate as a real metric |
| Delivery time vs. review score | Multi-table join, `DATEDIFF` | **1-star orders take ~2x longer to deliver than 5-star orders** (21.3 vs 10.6 avg days) |
| Seller performance segmentation | `CASE`, subquery, `HAVING` | Flagged 39 sellers as "High Volume, Low Satisfaction" - high revenue but weak reviews, worth business investigation |
| Regional delivery analysis | Multi-table join, aggregation | Delivery time varies **3x by state** - São Paulo averages 8.7 days vs. Roraima at 29.3 days |

### 4. Power BI Dashboard
3-page interactive report built on a fully-connected 9-table relational model (plus two pre-aggregated summary tables pulled via custom SQL for map and seller visuals).

---

## Dashboard Pages

### Overview
KPI cards (Total Orders, Total Revenue, Avg Review Score, Avg Delivery Days), a monthly order trend line, order status breakdown, and top 10 product categories by revenue - with a date range filter.

![Overview page](images/Overview.png)

### Delivery Performance & Customer Satisfaction
The project's headline insight, visualized: average delivery days by customer rating, review count distribution, a headline DAX-generated stat card, and a state-level map sized by average delivery time (larger bubble = slower delivery) - with a state filter.

![Delivery & Satisfaction page](images/Delivery%20&%20Satisfaction.png)

### Seller Performance & Risk Segmentation
Seller counts by performance tier, a revenue-vs-satisfaction scatter plot (one dot per seller, colored by tier), and a filtered table listing the specific sellers flagged as high-revenue-but-low-satisfaction - with a state filter.

![Sellers page](images/Sellers.png)

---

## Notable Debugging & Data Integrity Work

This project involved real, unscripted debugging rather than a clean first-try build - worth calling out since it reflects practical data engineering work:

- Diagnosed and fixed a MySQL foreign key violation caused by category values missing from the source translation table
- Diagnosed and fixed a partial-load failure (`order_items`) caused by product IDs absent from `products`, requiring a `TRUNCATE` + clean reload rather than a naive retry
- Caught a DAX measure bug where `order_delivered_carrier_date` was mistakenly used instead of `order_delivered_customer_date`, producing a delivery-time figure 4x too low - caught by cross-checking the DAX result against the independent SQL analysis
- Fixed a Power BI cross-filter direction issue where filtering by `review_score` wasn't propagating to the `orders` table by default, silently flattening a chart that should have shown a clear trend
- Worked around several "Sum of X" vs. "Don't summarize"/"Average" aggregation defaults in Power BI that produced misleading (though sometimes numerically coincidental) labels

---

## Repository Structure
'''
End-to-End E-Commerce Data Analysis/
├── data/
│ └── raw/ # original 9 Olist CSV files
├── notebooks/
│ └── e-commerce_data_analysis.ipynb # cleaning, transformation, MySQL load
├── sql/
│ ├── create_database.sql # schema: tables, primary/foreign keys
│ └── analysis_queries.sql # growth, delivery/review, seller segmentation, regional
├── powerbi/
│ └── olist_dashboard.pbix
└── README.md
'''


---

## Key Insights Summary

- **Delivery speed is the strongest lever on customer satisfaction found in this dataset** - 1-star orders take nearly twice as long to arrive as 5-star orders
- **That delivery gap is geographic, not random** - remote states see delivery times up to 3x longer than São Paulo, Brazil's primary seller hub
- **A small number of sellers (39 of ~1,761) combine high revenue with low satisfaction** - a targeted, high-leverage group for a business to investigate, rather than a broad seller-quality problem
