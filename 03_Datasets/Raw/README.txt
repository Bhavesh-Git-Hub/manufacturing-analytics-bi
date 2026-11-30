KANKARIA PROPERTIES — SYNTHETIC PRACTICE DATA
Period: July 2024–June 2026. All records, prices, names and operating assumptions are fictional, not company records. INR, kg and units as labeled. Sales represent same-day dispatch of available finished stock; no curing delay or tax modeled. Inventory is a daily snapshot; do not sum closing balances across dates. Material recipes are simplified training assumptions.

Relationships (one-to-many): products.product_id -> production, sales, recipes, finished_goods_inventory; materials.material_id -> recipes, material_usage, material_purchases; production.batch_id -> material_usage; machines.machine_id -> production, maintenance; customers.customer_id -> sales; suppliers.supplier_id -> material_purchases; employees.employee_id -> attendance, production.operator_id, sales.salesperson_id (use separate role dimensions or inactive relationships); calendar.date -> dated fact tables. Avoid bidirectional filters and ambiguous paths.

Practice: revenue and MoM growth, product contribution, rejection rate (sum rejected / sum produced), material usage variance and standard cost impact, shift/machine output, customer segmentation, inventory trends, absenteeism, downtime. Import CSVs using Power BI Get Data > Text/CSV or MySQL. Dates ISO YYYY-MM-DD.

Record counts (excluding headers):
products.csv: 10
materials.csv: 5
recipes.csv: 50
machines.csv: 3
customers.csv: 800
employees.csv: 100
suppliers.csv: 15
production.csv: 35,840
material_usage.csv: 179,200
sales.csv: 24,682
material_purchases.csv: 1,038
finished_goods_inventory.csv: 7,300
attendance.csv: 62,600
maintenance.csv: 114
calendar.csv: 730