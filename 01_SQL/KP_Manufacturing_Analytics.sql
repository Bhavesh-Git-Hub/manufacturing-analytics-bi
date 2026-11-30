-- KP MANUFACTURING INTELLIGENCE | Portfolio SQL
-- MySQL 8.0+ | Synthetic manufacturing dataset
-- Source: KP_SQL.sql (development script); original retained separately.
-- Prerequisites: 15 existing, populated source tables; select the target schema.
-- This is not a database bootstrap or a data-loading script.
-- Run sections 1-2 first and inspect results. Section 3 is OPTIONAL, ONE-TIME
-- schema setup for an unconstrained copy only; it is commented out for safety.
-- MySQL DDL implicitly commits. Back up data and inspect existing constraints.
-- Section 4 replaces views; run only in the intended project schema.
-- Sections 5-6 are read-only. No live execution has been performed in this review.
-- Existing view names, output aliases and RFM business rules are retained.
-- Material consumption costs use standard rates, not actual purchase prices.
-- USE your_project_schema;

-- ============================================================================
-- 01. DATABASE PROFILING
-- ============================================================================

SELECT
    TABLE_NAME,
    TABLE_ROWS,
    ROUND(DATA_LENGTH / 1024 / 1024, 2) AS Data_Size_MB
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_ROWS DESC;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    IS_NULLABLE,
    COLUMN_KEY
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- ============================================================================
-- 02. DATA QUALITY AND BUSINESS RECONCILIATION
-- ============================================================================

-- Master data uniqueness
SELECT
    'customers' AS Table_Name,
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT customer_id) AS Unique_IDs,
    COUNT(*) - COUNT(customer_id) AS Null_IDs,
    COUNT(customer_id) - COUNT(DISTINCT customer_id) AS Duplicate_IDs
FROM customers

UNION ALL

SELECT
    'products',
    COUNT(*),
    COUNT(DISTINCT product_id),
    COUNT(*) - COUNT(product_id),
    COUNT(product_id) - COUNT(DISTINCT product_id)
FROM products

UNION ALL

SELECT
    'employees',
    COUNT(*),
    COUNT(DISTINCT employee_id),
    COUNT(*) - COUNT(employee_id),
    COUNT(employee_id) - COUNT(DISTINCT employee_id)
FROM employees

UNION ALL

SELECT
    'materials',
    COUNT(*),
    COUNT(DISTINCT material_id),
    COUNT(*) - COUNT(material_id),
    COUNT(material_id) - COUNT(DISTINCT material_id)
FROM materials

UNION ALL

SELECT
    'machines',
    COUNT(*),
    COUNT(DISTINCT machine_id),
    COUNT(*) - COUNT(machine_id),
    COUNT(machine_id) - COUNT(DISTINCT machine_id)
FROM machines

UNION ALL

SELECT
    'suppliers',
    COUNT(*),
    COUNT(DISTINCT supplier_id),
    COUNT(*) - COUNT(supplier_id),
    COUNT(supplier_id) - COUNT(DISTINCT supplier_id)
FROM suppliers;

-- Sales reference and transaction checks
SELECT
COUNT(*) AS Total_Sales_Records,
SUM(CASE WHEN c.customer_id IS NULL
    THEN 1 ELSE 0 END) AS Invalid_Customers,
SUM(CASE WHEN p.product_id IS NULL
    THEN 1 ELSE 0 END) AS Invalid_Products,
SUM(CASE WHEN e.employee_id IS NULL
    THEN 1 ELSE 0 END) AS Invalid_Salesperson
FROM sales s
LEFT JOIN customers c
    ON s.customer_id= c.customer_id
LEFT JOIN products p
    ON s.product_id = p.product_id
LEFT JOIN employees e
    ON e.employee_id = s.salesperson_id
;
SELECT
COUNT(*) AS Total_Sales_Records,
SUM(CASE WHEN invoice_id IS NULL
    THEN 1 ELSE 0 END) AS Missing_Invoice_IDs,
SUM(CASE WHEN quantity IS NULL OR quantity <= 0
    THEN 1 ELSE 0 END) AS Invalid_Quantity,
SUM(CASE WHEN unit_price_inr IS NULL OR unit_price_inr <= 0
    THEN 1 ELSE 0 END) AS Invalid_Unit_Price,
SUM(CASE WHEN net_sales_inr IS NULL OR net_sales_inr < 0
    THEN 1 ELSE 0 END) AS Invalid_Net_Revenue,
SUM(CASE WHEN date IS NULL
    THEN 1 ELSE 0 END) AS Missing_Sales_Date
FROM sales
;
WITH Sales_matrix AS (
            SELECT ROUND(quantity*unit_price_inr,2) AS Expected_Revenue,
                   net_sales_inr
FROM sales)
SELECT
COUNT(*) AS Total_Sales_Records,
SUM(CASE WHEN ABS(Expected_Revenue - net_sales_inr)>1
    THEN 1 ELSE 0 END) AS Mismatched_Records,
ROUND(SUM(Expected_Revenue),2) AS Total_Expected_Revenue,
ROUND(SUM(net_sales_inr),2) AS Total_Recorded_Revenue,
ROUND(SUM(ABS(Expected_Revenue - net_sales_inr)),2) AS Total_Absolute_Discrepancy
FROM sales_matrix
;
-- Production: zero accepted or rejected units are valid
SELECT
COUNT(*) AS Total_Batches,
COUNT(batch_id)-COUNT(distinct(batch_id)) AS Duplicate_Batch_IDs,
SUM(CASE WHEN batch_id IS NULL THEN 1 ELSE 0 END) AS  Missing_Batch_IDs,
SUM(CASE WHEN produced_qty IS NULL OR produced_qty <= 0 THEN 1 ELSE 0 END) AS Invalid_Production_Quantity,
SUM(CASE WHEN good_qty IS NULL OR good_qty < 0 THEN 1 ELSE 0 END) AS Invalid_Accepted_Quantity,
SUM(CASE WHEN rejected_qty IS NULL OR rejected_qty < 0 THEN 1 ELSE 0 END) AS Invalid_Rejected_Quantity,
SUM(CASE WHEN (good_qty+rejected_qty) != produced_qty THEN 1 ELSE 0 END) AS Mismatched_Batches
FROM production
;
-- Material usage integrity
SELECT
COUNT(*) AS Total_Material_Usage_Records,
SUM( CASE WHEN batch_id IS NULL THEN 1 ELSE 0 END) AS Missing_Batch_IDs,
SUM( CASE WHEN material_id IS NULL THEN 1 ELSE 0 END) AS Missing_Material_IDs,
SUM( CASE WHEN mu.batch_id IS NOT NULL AND
        NOT EXISTS(
                    SELECT 1
                    FROM production p
                    WHERE p.batch_id = mu.batch_id
                    )
                    THEN 1 ELSE 0 END) AS Invalid_Batch_IDs,
SUM( CASE WHEN mu.material_id IS NOT NULL AND
        NOT EXISTS(
                    SELECT 1
                    FROM materials m
                    WHERE m.material_id = mu.material_id
                    )
                    THEN 1 ELSE 0 END) AS Invalid_Material_IDs,
COUNT(CASE WHEN mu.batch_id IS NOT NULL AND mu.material_id IS NOT NULL THEN 1 END )
-COUNT(DISTINCT mu.batch_id, mu.material_id) AS Duplicate_Batch_Material_Combinations
FROM material_usage mu
;
-- Recipe reconciliation: join on product AND material; tolerance 0.1 kg
WITH OVERALL_PRODUCTION_DATA AS(
    SELECT
        mu.batch_id,
        mu.material_id,
        mu.actual_kg,
        mu.expected_kg,
        p.product_id,
        r.material_id AS recipe_material_id,
        p.produced_qty,
        r.standard_kg_per_unit,
        r.standard_kg_per_unit* p.produced_qty AS Calculated_consumption
    FROM material_usage mu
    LEFT JOIN production p
        ON mu.batch_id = p.batch_id
    LEFT JOIN recipes r
        ON p.product_id = r.product_id
       AND mu.material_id = r.material_id
    )
    SELECT
    COUNT(*) AS Total_Material_Usage_Records,
    SUM(CASE WHEN recipe_material_id IS NULL THEN 1 ELSE 0 END) AS Missing_Recipes,
    ROUND(SUM(Calculated_consumption),2) AS Calculated_Standard_Consumption_KG,
    ROUND(SUM(expected_kg),2) AS Recorded_Expected_Consumption_KG,
    SUM(CASE WHEN
            ABS((Calculated_consumption) - expected_kg) >0.1 THEN 1 ELSE 0 END) AS Mismatched_Records,
    ROUND(SUM(ABS((Calculated_consumption)- expected_kg)),2) AS Total_Absolute_Discrepancy_KG
    FROM OVERALL_PRODUCTION_DATA
;
-- Invoice grain check
SELECT
    COUNT(*) AS Total_Records,
    COUNT(DISTINCT invoice_id) AS Unique_Invoices
FROM sales;

-- ============================================================================
-- 03. OPTIONAL ONE-TIME SCHEMA STANDARDIZATION
-- ============================================================================

-- Review existing keys and column types before enabling any DDL.
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
    AND COLUMN_NAME = 'date';
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_KEY
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
    AND COLUMN_KEY = 'PRI'
ORDER BY TABLE_NAME, ORDINAL_POSITION;
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM INFORMATION_SCHEMA.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
    AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME;

/*
ALTER TABLE sales
MODIFY COLUMN `date` DATE;
ALTER TABLE attendance
MODIFY COLUMN `date` DATE;

ALTER TABLE calendar
MODIFY COLUMN `date` DATE;

ALTER TABLE finished_goods_inventory
MODIFY COLUMN `date` DATE;

ALTER TABLE maintenance
MODIFY COLUMN `date` DATE;

ALTER TABLE material_purchases
MODIFY COLUMN `date` DATE;

ALTER TABLE production
MODIFY COLUMN `date` DATE;
ALTER TABLE customers
ADD PRIMARY KEY (customer_id);

ALTER TABLE products
ADD PRIMARY KEY (product_id);

ALTER TABLE employees
ADD PRIMARY KEY (employee_id);

ALTER TABLE materials
ADD PRIMARY KEY (material_id);

ALTER TABLE machines
ADD PRIMARY KEY (machine_id);

ALTER TABLE suppliers
ADD PRIMARY KEY (supplier_id);
ALTER TABLE production
ADD PRIMARY KEY (batch_id);

ALTER TABLE calendar
ADD PRIMARY KEY (date);

ALTER TABLE recipes
ADD PRIMARY KEY (product_id, material_id);

ALTER TABLE material_usage
ADD PRIMARY KEY (batch_id, material_id);

ALTER TABLE finished_goods_inventory
ADD PRIMARY KEY (`date`, product_id);
ALTER TABLE material_purchases
ADD PRIMARY KEY (receipt_id);

ALTER TABLE maintenance
ADD PRIMARY KEY (maintenance_id);

ALTER TABLE attendance
ADD PRIMARY KEY (`date`, employee_id);
ALTER TABLE sales
ADD PRIMARY KEY (invoice_id);
ALTER TABLE sales
ADD CONSTRAINT fk_sales_product
FOREIGN KEY (product_id)
REFERENCES products(product_id);

ALTER TABLE sales
ADD CONSTRAINT fk_sales_employee
FOREIGN KEY (salesperson_id)
REFERENCES employees(employee_id);

ALTER TABLE sales
ADD CONSTRAINT fk_sales_date
FOREIGN KEY (`date`)
REFERENCES calendar(`date`);

-- Added missing customer relationship; skip if equivalent FK already exists.
ALTER TABLE sales
    ADD CONSTRAINT fk_sales_customer
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id);

-- 1. PRODUCTION

ALTER TABLE production
ADD CONSTRAINT fk_prod_product
    FOREIGN KEY (product_id)
    REFERENCES products(product_id),
ADD CONSTRAINT fk_prod_machine
    FOREIGN KEY (machine_id)
    REFERENCES machines(machine_id),
ADD CONSTRAINT fk_prod_date
    FOREIGN KEY (`date`)
    REFERENCES calendar(`date`);

-- 2. MATERIAL USAGE

ALTER TABLE material_usage
ADD CONSTRAINT fk_usage_batch
    FOREIGN KEY (batch_id)
    REFERENCES production(batch_id),
ADD CONSTRAINT fk_usage_material
    FOREIGN KEY (material_id)
    REFERENCES materials(material_id);

-- 3. RECIPES

ALTER TABLE recipes
ADD CONSTRAINT fk_recipe_product
    FOREIGN KEY (product_id)
    REFERENCES products(product_id),
ADD CONSTRAINT fk_recipe_material
    FOREIGN KEY (material_id)
    REFERENCES materials(material_id);

-- 4. MATERIAL PURCHASES

ALTER TABLE material_purchases
ADD CONSTRAINT fk_purchase_material
    FOREIGN KEY (material_id)
    REFERENCES materials(material_id),
ADD CONSTRAINT fk_purchase_supplier
    FOREIGN KEY (supplier_id)
    REFERENCES suppliers(supplier_id),
ADD CONSTRAINT fk_purchase_date
    FOREIGN KEY (`date`)
    REFERENCES calendar(`date`);

-- 5. FINISHED GOODS INVENTORY

ALTER TABLE finished_goods_inventory
ADD CONSTRAINT fk_inventory_product
    FOREIGN KEY (product_id)
    REFERENCES products(product_id),
ADD CONSTRAINT fk_inventory_date
    FOREIGN KEY (`date`)
    REFERENCES calendar(`date`);

-- 6. ATTENDANCE

ALTER TABLE attendance
ADD CONSTRAINT fk_attendance_employee
    FOREIGN KEY (employee_id)
    REFERENCES employees(employee_id),
ADD CONSTRAINT fk_attendance_date
    FOREIGN KEY (`date`)
    REFERENCES calendar(`date`);

-- 7. MAINTENANCE

ALTER TABLE maintenance
ADD CONSTRAINT fk_maintenance_machine
    FOREIGN KEY (machine_id)
    REFERENCES machines(machine_id),
ADD CONSTRAINT fk_maintenance_date
    FOREIGN KEY (`date`)
    REFERENCES calendar(`date`);

*/

-- ============================================================================
-- 04. REUSABLE ANALYTICAL VIEWS
-- ============================================================================

-- Batch-material consumption
CREATE OR REPLACE VIEW vw_material_consumption AS
    SELECT
    p.batch_id,
    p.date,
    p.product_id,
    p.machine_id,
    mu.material_id,
    mu.expected_kg,
    mu.actual_kg,
    mu.actual_kg-mu.expected_kg AS variance_kg,
    mu.standard_cost_per_kg_inr,
    mu.expected_kg * mu.standard_cost_per_kg_inr AS expected_cost_inr,
    mu.actual_kg * mu.standard_cost_per_kg_inr AS actual_cost_inr,
    (mu.actual_kg - mu.expected_kg) * mu.standard_cost_per_kg_inr AS variance_cost_inr
    FROM  material_usage mu
        LEFT JOIN production p
            ON p.batch_id = mu.batch_id
        LEFT JOIN materials m
            ON mu.material_id = m.material_id
;
-- Batch production material costing
CREATE OR REPLACE VIEW vw_batch_production_cost AS
SELECT
    p.batch_id,
    p.date,
    p.product_id,
    p.machine_id,
    p.produced_qty,
    p.good_qty,
    p.rejected_qty,
    ROUND(SUM(vw.expected_cost_inr),2) AS total_expected_material_cost,
    ROUND(SUM(vw.actual_cost_inr),2) AS total_actual_material_cost,
    ROUND(SUM(vw.variance_cost_inr),2) AS total_material_variance_cost,
    ROUND(SUM(vw.expected_cost_inr)/ NULLIF(p.produced_qty, 0),4) AS expected_cost_per_unit,
    ROUND(SUM(vw.actual_cost_inr)/ NULLIF(p.produced_qty, 0),4) AS actual_cost_per_unit,
    ROUND(SUM(vw.actual_cost_inr)/NULLIF(p.good_qty,0),4) AS actual_cost_per_good_unit
    FROM production p
        LEFT JOIN vw_material_consumption vw
            ON p.batch_id = vw.batch_id
    GROUP BY p.batch_id,
    p.date,
    p.product_id,
    p.machine_id,
    p.produced_qty,
    p.good_qty,
    p.rejected_qty;

-- Purchase receipt costing
CREATE OR REPLACE VIEW vw_material_purchase_cost AS
   SELECT
   mp.receipt_id,
   mp.date,
   mp.material_id,
   mp.supplier_id,
   mp.quantity_kg,
   mp.unit_cost_inr AS purchase_cost_per_kg,
   m.cost_per_kg_inr AS standard_cost_per_kg,
   ROUND(mp.quantity_kg * mp.unit_cost_inr,2) AS total_purchase_cost,
   ROUND(mp.quantity_kg * m.cost_per_kg_inr,2) AS total_standard_cost,
   ROUND(mp.unit_cost_inr- m.cost_per_kg_inr,4) AS price_variance_per_kg,
   ROUND((mp.quantity_kg * mp.unit_cost_inr) - (mp.quantity_kg * m.cost_per_kg_inr),2) AS purchase_price_variance
   FROM material_purchases mp
        LEFT JOIN materials m
        ON m.material_id = mp.material_id
;
-- Daily product operations (inventory-anchored)
CREATE OR REPLACE VIEW vw_daily_product_operations AS
WITH daily_production AS(
    SELECT
            product_id,
            date,
            COUNT(batch_id) AS Total_batches,
            SUM(produced_qty) AS total_produced_qty,
            SUM(good_qty) AS total_good_qty,
            SUM(rejected_qty) AS total_rejected_qty
            FROM production
            GROUP BY product_id,date
            ),
     daily_sales AS(
     SELECT
            date,
            product_id,
            COUNT(DISTINCT invoice_id) AS total_transactions,
            SUM(quantity) AS total_sold_qty,
            ROUND(SUM(net_sales_inr),2) AS total_revenue_inr
            FROM sales
            GROUP BY product_id,date
            )
SELECT
    inv.date,
    inv.product_id,
    COALESCE(dprod.Total_batches,0) AS Produced_total_Batch,
    COALESCE(dprod.total_produced_qty,0) AS Produced_total_produced_qty,
    COALESCE(dprod.total_good_qty,0) AS Produced_total_good_qty,
    COALESCE(dprod.total_rejected_qty,0) AS Produced_total_rejected_qty,
    COALESCE(dsls.total_sold_qty,0) AS Overall_sold_qty,
    COALESCE(dsls.total_revenue_inr,0) AS Overall_revenue_inr,
    COALESCE(dsls.total_transactions,0) AS total_invoices,
    inv.opening_qty AS Opening_stock,
    inv.dispatch_qty AS Dispatch_stock,
    inv.closing_qty AS Closing_stock
FROM finished_goods_inventory inv
    LEFT JOIN daily_production dprod
     ON inv.date = dprod.date
     AND inv.product_id = dprod.product_id
    LEFT JOIN daily_sales dsls
    ON inv.date = dsls.date
    AND inv.product_id = dsls.product_id
;
-- Customer RFM (full sales history; reference date = latest sale + 1 day)
CREATE OR REPLACE VIEW vw_customer_rfm AS
WITH reference_date_cte AS(
    SELECT
    DATE_ADD(MAX(date),INTERVAL 1 DAY) AS ref_date
    FROM sales
    ),
Customer_Matrix AS(
    SELECT
    c.customer_id,
    c.customer_name,
    MIN(s.date) AS first_purchase_date,
    MAX(s.date) AS Last_purchase_date,
    DATEDIFF(rdc.ref_date, MAX(s.date)) AS recency_days,
    COUNT(DISTINCT s.invoice_id) AS Frequency,
    ROUND(COALESCE(SUM(s.net_sales_inr),0),2) AS monetary_value
    FROM customers c
    CROSS JOIN  reference_date_cte rdc
    LEFT JOIN sales s
        ON c.customer_id = s.customer_id
    GROUP BY
    c.customer_id,c.customer_name,rdc.ref_date
    ),
rfm_score AS(
    SELECT
        customer_id,
        customer_name,
        first_purchase_date,
        last_purchase_date,
        recency_days,
        frequency,
        monetary_value,
        CASE WHEN
            frequency > 0  THEN NTILE(5) OVER ( PARTITION BY CASE WHEN frequency > 0 THEN 1 ELSE 0 END
            ORDER BY recency_days DESC,customer_id ASC
                            ) ELSE NULL
                            END AS r_score,
        CASE WHEN
            frequency > 0 THEN NTILE(5) OVER (PARTITION BY CASE WHEN frequency > 0 THEN 1 ELSE 0 END
            ORDER BY Frequency ASC, customer_id ASC
                            ) ELSE NULL
                            END AS f_score,
        CASE WHEN
            frequency > 0 THEN NTILE(5) OVER (PARTITION BY CASE WHEN frequency > 0 THEN 1 ELSE 0 END
            ORDER BY monetary_value ASC, customer_id ASC
                            ) ELSE NULL
                            END AS m_score
    FROM Customer_Matrix
)
SELECT
    customer_id,
    customer_name,
    first_purchase_date,
    last_purchase_date,
    recency_days,
    frequency,
    monetary_value,
    r_score,
    f_score,
    m_score,
    CASE
        WHEN frequency > 0 THEN CONCAT(r_score, f_score, m_score)
        ELSE NULL
    END AS rfm_score,
    CASE
        WHEN frequency = 0 THEN 'No Purchases'
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN f_score >= 4 THEN 'Loyal Customers'
        WHEN m_score >= 4 THEN 'Big Spenders'
        WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
        WHEN r_score = 1 THEN 'Lost Customers'
        WHEN r_score >= 4 AND f_score >= 2 THEN 'Potential Loyalists'
        WHEN r_score >= 4 THEN 'Recent Customers'
        ELSE 'Regular Customers'
    END AS customer_segment
    from rfm_score
;
-- ============================================================================
-- 05. ANALYTICAL OUTPUT AND RECONCILIATION
-- ============================================================================

-- Compare view grain counts against source tables.
SELECT 'material_consumption' AS dataset, (SELECT COUNT(*) FROM material_usage) AS source_rows,
       (SELECT COUNT(*) FROM vw_material_consumption) AS view_rows
UNION ALL
SELECT 'batch_production_cost', (SELECT COUNT(*) FROM production),
       (SELECT COUNT(*) FROM vw_batch_production_cost)
UNION ALL
SELECT 'material_purchase_cost', (SELECT COUNT(*) FROM material_purchases),
       (SELECT COUNT(*) FROM vw_material_purchase_cost)
UNION ALL
SELECT 'daily_product_operations', (SELECT COUNT(*) FROM finished_goods_inventory),
       (SELECT COUNT(*) FROM vw_daily_product_operations)
UNION ALL
SELECT 'customer_rfm', (SELECT COUNT(*) FROM customers),
       (SELECT COUNT(*) FROM vw_customer_rfm);

-- Customer RFM reconciliation and segment summary.
SELECT
    COUNT(*) AS Total_Customers,
    COUNT(DISTINCT customer_id) AS Unique_Customers,
    SUM(frequency) AS Total_Invoices,
    ROUND(SUM(monetary_value), 2) AS Total_Revenue
FROM vw_customer_rfm;

   SELECT
    customer_segment,
    COUNT(*) AS Total_Customers,
    ROUND(SUM(monetary_value), 2) AS Total_Revenue,
    ROUND(AVG(recency_days), 2) AS Avg_Recency,
    ROUND(AVG(frequency), 2) AS Avg_Frequency
FROM vw_customer_rfm
GROUP BY customer_segment
ORDER BY Total_Revenue DESC;

-- Compare RFM and daily operations totals with source sales.
-- Daily operations is anchored to inventory dates/products; differences need review.
SELECT 'source_sales' AS dataset, COUNT(DISTINCT invoice_id) AS invoices,
       ROUND(SUM(net_sales_inr), 2) AS revenue_inr FROM sales
UNION ALL
SELECT 'customer_rfm', SUM(frequency), ROUND(SUM(monetary_value), 2) FROM vw_customer_rfm
UNION ALL
SELECT 'daily_operations', SUM(total_invoices), ROUND(SUM(Overall_revenue_inr), 2)
FROM vw_daily_product_operations;

-- ============================================================================
-- 06. INDEX AND EXECUTION PLAN INSPECTION
-- ============================================================================

SHOW INDEX FROM production;
SHOW INDEX FROM material_usage;
SHOW INDEX FROM materials;

EXPLAIN
SELECT mu.batch_id
FROM material_usage mu
WHERE NOT EXISTS (
    SELECT 1
    FROM production p
    WHERE p.batch_id = mu.batch_id
);
