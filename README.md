# ### [End-to-End Manufacturing Analytics & Business Intelligence Solution](https://github.com/Bhavesh-Git-Hub/manufacturing-analytics-bi)
**MySQL · SQL · Python · Pandas · Power BI · DAX**

An independent analytics portfolio project for a simulated precast concrete and construction materials manufacturer. The solution connects operational data, financial KPIs and management reporting across nine business areas, demonstrating the full workflow from relational database design to business intelligence.

> **Data disclosure:** All source records, names, prices and operating assumptions are synthetic. The Kankaria branding in the report is scenario context, not evidence of actual company performance or realized business savings.

[Project case study (PDF)](06_Documentation/KP_Manufacturing_Analytics_Case_Study.pdf) · [Power BI report (PBIX)](04_PowerBI/KP_Manufacturing_Analytics.pbix) · [DAX reference](04_PowerBI/DAX_Measures.md) · [Dashboard gallery](#dashboard-portfolio) · [Reproduction guide](#reproduction-guide)

## Executive dashboard

![Executive overview of manufacturing performance](05_Dashboards/01_Executive_Overview.png)

*Dashboard snapshot: 1 July 2024–30 June 2026; product selection: All. Monetary figures are in INR.*

## Project at a glance

| Component | Scope |
| --- | ---: |
| Source dataset | 15 CSV files / 312,487 records |
| MySQL database | 15 tables, 15 primary keys, 20 foreign keys |
| SQL analytical views | 5 |
| Python analytical exports | 8 CSV files / 311,574 records |
| Power BI semantic model | 16 tables (7 facts, 7 dimensions, RFM and measures) |
| Power BI relationships | 21 active relationships |
| DAX measure inventory | 87 measures |
| Power BI report | 9 dashboard pages |
| Manufacturing reporting period | July 2024–June 2026 |
| Customer and employee population | 800 customers / 100 employees |

Source and processed row counts refer to different dataset collections; they are not additive or expected to be equal. The eight processed exports were generated successfully on the local MySQL database and their row counts matched expectations.

## Business problem and objectives

Manufacturing data spans commercial, production, procurement and resource-management activities. Separate reports can obscure the relationships between revenue, manufacturing quality, material cost, stock availability and operational continuity.

This project builds a centralized reporting framework to:

- Monitor revenue, product performance and customer purchasing behaviour.
- Evaluate production volume, rejection rates and output by machine.
- Quantify material usage and cost deviations, and monitor purchase price variance.
- Track finished goods balances, dispatch quantities and inventory coverage.
- Review equipment downtime, maintenance expenditure and employee attendance.
- Translate descriptive findings into investigation priorities and business recommendations.

## Solution architecture

```text
15 synthetic source CSVs
        |
        | Manual import into MySQL
        v
Relational database (15 tables, 20 foreign keys)
        |
SQL profiling, validation and 5 analytical views
        |
        +---------------------------------------+
        |                                       |
        v                                       v
Power BI MySQL connector                  Python + Pandas
(source tables and views)                 (read-only extraction)
        |                                       |
        v                                       v
Power BI semantic model                   8 processed CSV exports
(16 tables, 21 active relationships)      (reusable analytical datasets)
        |
        | 87 DAX measures
        v
9 report pages: executive and departmental analytics
        |
        v
Business insights and decision support
```

The PBIX connects directly to MySQL through Power Query; this describes its data source, not a claim of DirectQuery storage mode or real-time reporting. The report includes an embedded model. The Python extractor is a reconstructed, locally tested complementary workflow that generates reusable CSV datasets; these exports are not a required input to the existing PBIX. No scheduled ETL or automatic refresh deployment is claimed.

## Technical implementation

### 1. MySQL and SQL analytics

[Database schema](01_SQL/Database_Schema.sql) contains the exported table definitions, types, primary keys and foreign keys. The [analytics script](01_SQL/KP_Manufacturing_Analytics.sql) contains profiling, quality checks, optional schema standardization, five view definitions, reconciliation queries and index/execution-plan inspection.

| Analytical view | Grain and purpose |
| --- | --- |
| `vw_material_consumption` | Batch–material; expected/actual usage, quantity and standard-rate cost variance |
| `vw_batch_production_cost` | Production batch; aggregated material costs and costs per unit |
| `vw_material_purchase_cost` | Purchase receipt; purchase cost, standard cost and price variance |
| `vw_daily_product_operations` | Inventory date–product; production, sales, dispatch and stock balances |
| `vw_customer_rfm` | Customer; recency, frequency, monetary scoring and segmentation |

The SQL implementation uses joins, common table expressions, conditional aggregations, `NTILE`, `NULLIF` and metadata inspection. The daily operations view aggregates sales and production before joining to inventory at date–product grain to reduce the risk of multiplying transactional rows. It is inventory-anchored, so sales or production combinations missing from inventory require reconciliation.

### 2. Python and Pandas

[Extraction script](02_Python/extract_manufacturing_data.py) uses MySQL Connector/Python and Pandas to:

- Connect using interactive credentials or environment variables (no embedded password).
- Query a read-only transaction and extract eight datasets at their intended grains.
- Check for empty datasets, missing key values and duplicate keys.
- Stage the CSV files before writing them to the processed directory.
- Prevent overwriting existing outputs unless explicitly requested.

The raw files were originally imported into MySQL manually. Python is used for downstream extraction, not for initial ingestion or as the existing PBIX's data connection.

### 3. Power BI semantic model

![Power BI semantic model with dimension and fact tables](04_PowerBI/Semantic_Model.png)

Power Query connects to the MySQL database, retrieving source tables and analytical views. The model uses shared dimensions and fact tables, a customer RFM snapshot, and a centralized `_Measures` table. Synchronized reporting-period and product slicers support relevant pages; HR has its own reporting period. The RFM segmentation chart is independent of reporting-period and product selections.

### 4. DAX and performance measurement

The [DAX Markdown reference](04_PowerBI/DAX_Measures.md) and [Excel inventory](04_PowerBI/DAX_Measures.xlsx) document 87 measures. The documentation preserves the original 86 exported expressions and includes the subsequently created latest-month growth measure.

Selected example — net material cost variance:

```dax
Material Cost Variance % =
DIVIDE(
    [Total Material Cost Variance],
    [Total Expected Material Cost]
)
```

This measures net cost deviation against expected material cost. The numerator is actual less expected cost. Consumption costs use standard material rates rather than actual purchase prices.

Gross excess material cost is a separate measure:

```dax
Excess Material Cost =
SUMX (
    'Fact_Material_Consumption',
    MAX (
        0,
        'Fact_Material_Consumption'[actual_cost_inr] -
        'Fact_Material_Consumption'[expected_cost_inr]
    )
)
```

The latter sums positive row-level deviations without offsetting favorable variances. The two measures answer different business questions. An exact cross-fact financial reconciliation remains open.

## Dashboard portfolio

Select a dashboard to view its full-resolution screenshot.

| Page | Business coverage | Preview |
| --- | --- | --- |
| 01. Executive Overview | Consolidated revenue, material cost, yield and product contribution | [View](05_Dashboards/01_Executive_Overview.png) |
| 02. Sales & Revenue | Monthly revenue, growth, leading products and customers | [View](05_Dashboards/02_Sales_Analytics.png) |
| 03. Customer Analytics | Customer contribution, purchase frequency and RFM segmentation | [View](05_Dashboards/03_Customer_Analytics.png) |
| 04. Production | Production volume, quality, machine output and target achievement | [View](05_Dashboards/04_Production_Performance.png) |
| 05. Material Consumption | Expected vs actual usage, quantity variance and gross excess cost | [View](05_Dashboards/05_Material_Consumption.png) |
| 06. Procurement | Purchase spend, supplier contribution and price variance | [View](05_Dashboards/06_Procurement_Analytics.png) |
| 07. Inventory | Stock snapshots, dispatch, inventory movement and coverage | [View](05_Dashboards/07_Inventory_Analytics.png) |
| 08. Maintenance | Equipment downtime, maintenance frequency and costs | [View](05_Dashboards/08_Maintenance_Analytics.png) |
| 09. HR & Attendance | Attendance, working hours and workforce availability | [View](05_Dashboards/09_HR_Attendance.png) |

## Key findings and recommended actions

The figures below are displayed values from the synthetic report; M = million, K = thousand.

| Business area | Observed result | Recommended investigation |
| --- | --- | --- |
| Sales | INR 416.65M revenue; top five products contribute 55.13%; June 2026 revenue grew 0.69% vs May | Review product mix and investigate monthly fluctuations |
| Customers | 800 customers; top ten contribute 1.91%; average revenue per customer INR 520.82K | Use RFM segments for targeted retention and engagement |
| Production | 30.31M units produced, 29.88M accepted, approximately 425K rejected; yield 98.60%; target achievement 98.49% | Investigate rejection drivers by machine, product and period |
| Materials | 138.76M kg actual vs 137.73M kg expected; INR 1.94M gross excess cost; 0.75% net cost variance | Prioritize cement's cost impact and stone dust's quantity variance |
| Procurement | INR 223.09M spend; 139.14M kg purchased; 1.36% purchase price variance | Review purchase prices by supplier and material |
| Inventory | Approximately 22K closing units; 0.53 days coverage | Evaluate demand, replenishment and appropriate safety stock |
| Maintenance | 114 events, 247.73 downtime hours, INR 1.07M cost | Investigate Paver Press B, which leads displayed maintenance cost and downtime |
| HR | 100 employees; 96.47% attendance in displayed date range | Examine absenteeism and workforce availability using comparable periods |

### Material cost: quantity is not the same as financial impact

Stone dust has the largest displayed quantity variance (375.04K kg), while cement accounts for 59.42% of gross excess material cost (approximately INR 1.15M). Cost-control priorities should therefore consider both usage and standard cost per kg.

### Customer segmentation

The historical RFM snapshot includes 191 Loyal Customers, 152 Regular Customers, 129 Champions, 98 Potential Loyalists, 80 Lost Customers, 52 Big Spenders, 52 Recent Customers and 46 At Risk customers. These counts total 800.

RFM uses the latest sale date plus one day as the reference date, five quantile-based scoring groups for purchasing customers, and rule-based classification. Segment labels reflect the implemented rules, not independently confirmed churn or loyalty. They are not recalculated as report slicers change.

The recommendations are analytical hypotheses, not implemented improvements or verified financial savings.

## Repository structure

```text
manufacturing-analytics-bi/
├── 01_SQL/
│   ├── Database_Schema.sql
│   └── KP_Manufacturing_Analytics.sql
├── 02_Python/
│   └── extract_manufacturing_data.py
├── 03_Datasets/
│   ├── Raw/                     # 15 source CSVs and README.txt
│   └── Processed/               # 8 analytical CSVs
├── 04_PowerBI/
│   ├── KP_Manufacturing_Analytics.pbix
│   ├── DAX_Measures.xlsx
│   ├── DAX_Measures.md
│   └── Semantic_Model.png
├── 05_Dashboards/               # 9 numbered dashboard PNGs
├── 06_Documentation/
│   └── KP_Manufacturing_Analytics_Case_Study.pdf
├── requirements.txt
├── .gitignore
└── README.md
```

[Source dataset notes and record counts](03_Datasets/Raw/README.txt)

## Reproduction guide

### Prerequisites

- MySQL 8.0 or compatible newer MySQL release (source server: 8.0.44).
- A Python environment with `pandas` and `mysql-connector-python`; see [requirements.txt](requirements.txt).
- MySQL Workbench or another CSV import client.
- A compatible version of Power BI Desktop on Windows to open the PBIX file.

Opening the included PBIX is the quickest way to explore the report. Refreshing the report on another machine requires an accessible MySQL instance with the source tables and views, compatible connector prerequisites, and locally configured connection credentials. The original report references a private network address; it is not a publicly accessible database endpoint. The full restoration procedure below has not yet been tested from a clean database.

### Step 1 — Restore the schema

Use a **new, empty database** (do not run against an existing working schema). For example, from the repository root:

```bash
mysql -u root -p -e "CREATE DATABASE manufacturing_analytics CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;"
mysql -u root -p manufacturing_analytics < 01_SQL/Database_Schema.sql
```

Adjust the username, host or port to your own installation. The dump creates tables, not the database itself. It temporarily disables foreign-key checks while creating tables and restores the prior settings at the end. It does not contain source data.

### Step 2 — Import the raw CSVs

Import each file from `03_Datasets/Raw/` into the corresponding **existing** table (matching the CSV header to the table columns, UTF-8, comma-delimited, header row present).

Load parent/master tables first: `calendar`, `customers`, `employees`, `machines`, `materials`, `products`, `suppliers`.

Then load `recipes`, `production`, `sales`, `material_purchases`, `finished_goods_inventory`, `attendance`, `maintenance`, and finally `material_usage` (which references production). Keep foreign-key checks enabled during data import. Validate row counts against the source README.

### Step 3 — Create the analytical views

Select the new schema in MySQL Workbench and open `01_SQL/KP_Manufacturing_Analytics.sql`.

- Run profiling and data-quality sections (01–02) and review the outputs.
- Leave optional schema-altering statements in section 03 commented out: the dump already includes keys and constraints.
- Run section 04 to create the five analytical views, then sections 05–06 for reconciliation and index inspection.

The view definitions use `CREATE OR REPLACE VIEW`; use only the intended project database.

### Step 4 — Set up Python and extract analytical datasets

Run from the repository root on macOS/Linux:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python 02_Python/extract_manufacturing_data.py --database manufacturing_analytics --output ./local_exports
```

On Windows PowerShell, use `python -m venv .venv` and `.\.venv\Scripts\Activate.ps1` to create and activate the environment.

The script asks for your MySQL username and password if they are not supplied via supported environment variables. Password entry is hidden. Default connection is `127.0.0.1:3306`; use `--host`, `--port` and `--user` if needed. It also supports `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_NAME` and `DB_PASSWORD`.

The example exports to `local_exports/` to preserve the checked-in reference CSVs. Without `--output`, the default is `03_Datasets/Processed/`; if output files already exist, the script refuses replacement unless `--overwrite` is explicitly supplied. Do not use overwrite unless you intend to replace the files.

Expected export counts:

| CSV | Rows |
| --- | ---: |
| `customer_rfm.csv` | 800 |
| `fact_attendance.csv` | 62,600 |
| `fact_daily_operations.csv` | 7,300 |
| `fact_maintenance.csv` | 114 |
| `fact_material_consumption.csv` | 179,200 |
| `fact_material_purchase.csv` | 1,038 |
| `fact_production.csv` | 35,840 |
| `fact_sales.csv` | 24,682 |
| **Total** | **311,574** |

### Step 5 — Explore the Power BI report

Download [KP_Manufacturing_Analytics.pbix](04_PowerBI/KP_Manufacturing_Analytics.pbix) and open in compatible Power BI Desktop. Explore all nine pages and the model view. Refer to the semantic model diagram and DAX documentation for the intended relationships and calculations.

The PBIX includes an embedded model and MySQL-based Power Query connections. To refresh it against your restored database:

1. Install any MySQL connector prerequisites required by your Power BI Desktop installation.
2. Open **File → Options and settings → Data source settings → Data sources in current file**, and change the MySQL server and database to your own accessible instance.
3. In **Transform data**, review the navigation steps for each source query. The original queries may explicitly reference `KP_PRAC_FULL_SET` in their `Schema` fields; if using the example `manufacturing_analytics` schema, update those references as needed (or restore into a new, empty schema with the original name instead).
4. Authenticate locally, apply changes and refresh. Check table counts, relationships and KPIs against the documented outputs.

The processed CSVs are reference exports and an optional starting point for rebuilding a model; the existing report does not consume them directly. The Python extractor is not a complete automated semantic-model deployment. Cross-machine refresh has not been tested.

## Validation and limitations

**Completed checks:** source CSV counts, SQL object inventory (15 tables / 5 views), exported schema definitions (15 primary keys / 20 foreign keys), live Python extraction and eight CSV row-count matches, selected KPI cross-checks and dashboard formatting/slicer tests.

**Open items and scope:**

- Synthetic data and simplified recipes, same-day dispatch assumptions and no tax or curing-delay model limit real-world conclusions.
- Raw attendance covers 1 July 2024–30 June 2026; the HR screenshot is filtered to 2 March 2026. Attendance totals and monthly trends should not be interpreted as full-period results; the reason for the shorter report selection has not been reconciled.
- The latest-month growth card compares the latest selected calendar month with the preceding month. It was cross-checked for June 2026 and the full selected period (0.69%), not every possible filter or partial month.
- The gross excess material cost and net material cost variance use different definitions. Exact cross-table financial reconciliation has not been completed.
- Closing inventory is a snapshot: do not sum closing balances across dates. Stock coverage alone does not establish an actual stockout.
- The model uses a fixed historical RFM snapshot and not dynamic segmentation.
- Clean database restoration, cross-machine PBIX refresh and exhaustive field-level reconciliation remain untested. The case study was written before direct MySQL connectivity was confirmed; the architecture in this README supersedes any earlier depiction of CSV exports as the PBIX input. The DAX reference is a documentation snapshot rather than a fresh live export.
- The database uses `DOUBLE` for some costs; fixed-precision `DECIMAL` is a potential future improvement.
- The case study may retain an earlier customer-page title in its screenshot; use the dashboard gallery for the latest captures.

## Future enhancements

Dynamic RFM segmentation, automated refresh, demand forecasting, safety-stock modelling, statistical process control, preventive/predictive maintenance analytics, role-based reporting and more comprehensive data reconciliation.

## About this project

**Author:** Bhavesh Datt Sharma  
**Focus:** Data Analytics · Business Analysis · Business Intelligence · Operations Analytics

This project demonstrates SQL analysis, relational and dimensional modelling, Python-based data extraction, DAX KPI development, dashboard design and business-oriented interpretation of analytical findings.

[GitHub profile](https://github.com/Bhavesh-Git-Hub) · [Detailed project case study](06_Documentation/KP_Manufacturing_Analytics_Case_Study.pdf)

*Independent portfolio project using synthetic data.*
