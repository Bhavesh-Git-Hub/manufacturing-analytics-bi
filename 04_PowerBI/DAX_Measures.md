# Manufacturing Analytics — DAX Measure Reference

**87 measures | Power BI | `_Measures`**

## Scope and provenance

- 87 expressions reproduced from `KP_Manufacturing_DAX_Measures.xlsx`.

## Measure inventory

| Display folder | Measures |
|---|---:|
| 01 - Sales & Revenue | 10 |
| 02 - Production | 23 |
| 03 - Material Consumption | 8 |
| 04 - Procurement | 6 |
| 05 - Inventory | 6 |
| 06 - Customer Analytics | 6 |
| 07 - Maintenance | 5 |
| 08 - HR & Attendance | 5 |
| 09 - Time Intelligence | 7 |
| 10 - Executive KPIs | 6 |
| (Unassigned) | 5 |
| **Total** | **87** |

## 01 - Sales & Revenue

### All Products Revenue

Revenue with product dimension filters removed.

Source: Original workbook.

```dax
All Products Revenue =
CALCULATE(
    [Total Revenue],
    ALL(Dim_Product)
)
```

### Average Invoice Value

Average net revenue per distinct invoice, rounded to two decimals.

Source: Original workbook.

```dax
Average Invoice Value =
ROUND(
                DIVIDE(SUM(Fact_Sales[net_sales_inr]),
                DISTINCTCOUNT(Fact_Sales[invoice_id]),0)
                ,2)
```

### Average Selling Price

Revenue per unit sold.

Source: Original workbook.

```dax
Average Selling Price =
DIVIDE([Total Revenue],[Total Units Sold])
```

### Product Revenue Contribution %

Product revenue as a share of all-products revenue.

Source: Original workbook.

```dax
Product Revenue Contribution % =
DIVIDE(
    [Total Revenue],
    [All Products Revenue]
)
```

### Product Revenue Rank

Dense ranking of products by revenue when revenue is available.

Source: Original workbook.

```dax
Product Revenue Rank =
IF(
    NOT ISBLANK([Total Revenue]),
    RANKX(
        All(Dim_Product),[Total Revenue],,DESC,Dense))
```

### Top 3 Products Revenue

Revenue from the three highest-revenue products, with product ID tie-break.

Source: Original workbook.

```dax
Top 3 Products Revenue =
CALCULATE([Total Revenue],TOPN(3,ALL(Dim_Product),[Total Revenue],DESC,Dim_Product[product_id], ASC))
```

### Total Customers

Number of distinct nonblank customer IDs in sales.

Source: Original workbook.

```dax
Total Customers =
DISTINCTCOUNTNOBLANK(Fact_Sales[customer_id])
```

### Total Invoices

Number of distinct sales invoices.

Source: Original workbook.

```dax
Total Invoices =
DISTINCTCOUNT(Fact_Sales[invoice_id])
```

### Total Revenue

Total recorded net sales revenue in INR.

Source: Original workbook.

```dax
Total Revenue =
SUM(Fact_Sales[net_sales_inr])
```

### Total Units Sold

Total quantity sold.

Source: Original workbook.

```dax
Total Units Sold =
SUM(Fact_Sales[quantity])
```

## 02 - Production

### Active Production Days

Number of dates with positive production.

Source: Original workbook.

```dax
Active Production Days =
CALCULATE(
    DISTINCTCOUNT(Fact_Production[date]),
    Fact_Production[produced_qty] > 0
)
```

### Actual Cost Per Good Unit

Actual material cost per accepted unit.

Source: Original workbook.

```dax
Actual Cost Per Good Unit =
DIVIDE(
    [Total Actual Material Cost],
    [Total Good Qty]
)

```

### Actual Cost Per Unit

Actual material cost per produced unit.

Source: Original workbook.

```dax
Actual Cost Per Unit =
DIVIDE(
    [Total Actual Material Cost],
    [Total Production Qty]
)
```

### All Machines Production Qty

Production quantity with machine dimension filters removed.

Source: Original workbook.

```dax
All Machines Production Qty =
CALCULATE(
    [Total Production Qty],
    ALL(Dim_Machine)
)
```

### Average Daily Production

Produced units per active production day.

Source: Original workbook.

```dax
Average Daily Production =
DIVIDE(
    [Total Production Qty],
    [Active Production Days]
)
```

### Average Good Qty Per Batch

Average accepted units per batch.

Source: Original workbook.

```dax
Average Good Qty Per Batch =
DIVIDE(
    [Total Good Qty],
    [Total Production Batches]
)
```

### Average Production Per Batch

Average produced units per batch.

Source: Original workbook.

```dax
Average Production Per Batch =
DIVIDE(
    [Total Production Qty],
    [Total Production Batches]
)
```

### Estimated Rejection Material Cost

Estimated material cost attributable to rejected units using batch average cost.

Source: Original workbook.

```dax
Estimated Rejection Material Cost =
SUMX(
    Fact_Production,
    Fact_Production[rejected_qty] * 
    DIVIDE(
        Fact_Production[total_actual_material_cost],
        Fact_Production[produced_qty]
    )
)
```

### Expected Cost Per Unit

Expected material cost per produced unit.

Source: Original workbook.

```dax
Expected Cost Per Unit =
DIVIDE(
    [Total Expected Material Cost],
    [Total Production Qty]
)
```

### Machine Production Contribution %

Machine output as a proportion of all-machine output.

Source: Original workbook.

```dax
Machine Production Contribution % =
DIVIDE(
    [Total Production Qty],
    [All Machines Production Qty]
)
```

### Machine Production Rank

Machine production ranking within the measure's scope conditions.

Source: Original workbook.

```dax
Machine Production Rank =
IF(
    (ISINSCOPE(Dim_Machine[machine_name]) || ISINSCOPE(Dim_Machine[machine_id]))
        && [Total Production Qty] > 0,
    RANKX(
        FILTER(
            ALL(Dim_Machine),
            [Total Production Qty] > 0
        ),
        [Total Good Qty],
        ,
        DESC,
        DENSE
    )
)

```

### Machine Rejection Rank

Machine rejection ranking within the measure's scope conditions.

Source: Original workbook.

```dax
Machine Rejection Rank =
IF(
    (ISINSCOPE(Dim_Machine[machine_name]) || ISINSCOPE(Dim_Machine[machine_id]))
        && [Total Production Qty] > 0,
    RANKX(
        FILTER(
            ALL(Dim_Machine),
            [Total Production Qty] > 0
        ),
        [Rejection Rate %],
        ,
        DESC,
        DENSE
    )
)

```

### Material Cost Variance %

Net material cost variance relative to expected material cost.

Source: Original workbook.

```dax
Material Cost Variance % =
DIVIDE(
    [Total Material Cost Variance],
    [Total Expected Material Cost]
)
```

### Production Target Achievement %

Actual production compared with nominal batch output summed across batches.

Source: Original workbook.

```dax
Production Target Achievement % =
VAR ExpectedProduction = 
    SUMX(
        Fact_Production,
        RELATED(Dim_Product[nominal_batch_units])
    )
RETURN
    DIVIDE(
        [Total Production Qty],
        ExpectedProduction
    )

```

### Production Yield %

Accepted quantity divided by total production quantity.

Source: Original workbook.

```dax
Production Yield % =
DIVIDE([Total Good Qty],[Total Production Qty])
```

### Rejection Rate %

Rejected quantity divided by total production quantity.

Source: Original workbook.

```dax
Rejection Rate % =
DIVIDE(
    [Total Rejected Qty],
    [Total Production Qty]
)
```

### Total Actual Material Cost

Total actual-consumption material cost from production batches.

Source: Original workbook.

```dax
Total Actual Material Cost =
SUM(Fact_Production[total_actual_material_cost])
```

### Total Expected Material Cost

Total expected material cost from production batches.

Source: Original workbook.

```dax
Total Expected Material Cost =
SUM(Fact_Production[total_expected_material_cost])
```

### Total Good Qty

Total accepted production quantity.

Source: Original workbook.

```dax
Total Good Qty =
SUM(Fact_Production[good_qty])
```

### Total Material Cost Variance

Net difference between actual and expected material cost.

Source: Original workbook.

```dax
Total Material Cost Variance =
[Total Actual Material Cost] - [Total Expected Material Cost]
```

### Total Production Batches

Number of distinct production batches.

Source: Original workbook.

```dax
Total Production Batches =
DISTINCTCOUNT(Fact_Production[batch_id])
```

### Total Production Qty

Total quantity produced.

Source: Original workbook.

```dax
Total Production Qty =
SUM(Fact_Production[produced_qty])
```

### Total Rejected Qty

Total rejected production quantity.

Source: Original workbook.

```dax
Total Rejected Qty =
SUM(Fact_Production[rejected_qty])
```

## 03 - Material Consumption

### Excess Material Cost

Gross positive row-level excess material cost, excluding favourable variances.

Source: Original workbook.

```dax
Excess Material Cost =
SUMX (
    'Fact_Material_Consumption',
    MAX ( 0, 'Fact_Material_Consumption'[actual_cost_inr] - 'Fact_Material_Consumption'[expected_cost_inr] )
)

```

### Material Quantity Variance %

Net quantity variance relative to expected consumption.

Source: Original workbook.

```dax
Material Quantity Variance % =
DIVIDE (
    SUM ( 'Fact_Material_Consumption'[actual_kg] ) - SUM ( 'Fact_Material_Consumption'[expected_kg] ),
    SUM ( 'Fact_Material_Consumption'[expected_kg] )
)
```

### Material Quantity Variance Kg

Net material quantity variance in kilograms.

Source: Original workbook.

```dax
Material Quantity Variance Kg =
SUM(Fact_Material_Consumption[variance_kg])
```

### Material Savings Cost

Sum of positive row-level material cost savings.

Source: Original workbook.

```dax
Material Savings Cost =
SUMX (
    'Fact_Material_Consumption',
    MAX ( 0, 'Fact_Material_Consumption'[expected_cost_inr] - 'Fact_Material_Consumption'[actual_cost_inr] )
)
```

### Total Actual Material Kg

Total actual material consumption in kilograms.

Source: Original workbook.

```dax
Total Actual Material Kg =
SUM(Fact_Material_Consumption[actual_kg])
```

### Total Excess Consumption Kg

Sum of positive row-level excess consumption, without offsetting savings.

Source: Original workbook.

```dax
Total Excess Consumption Kg =
SUMX (
    'Fact_Material_Consumption',
    MAX ( 0, 'Fact_Material_Consumption'[actual_kg] - 'Fact_Material_Consumption'[expected_kg] )
)

```

### Total Expected Material Kg

Total expected material consumption in kilograms.

Source: Original workbook.

```dax
Total Expected Material Kg =
SUM(Fact_Material_Consumption[expected_kg])
```

### Total Material Savings Kg

Sum of positive row-level material quantity savings.

Source: Original workbook.

```dax
Total Material Savings Kg =
SUMX (
    'Fact_Material_Consumption',
    MAX ( 0, 'Fact_Material_Consumption'[expected_kg] - 'Fact_Material_Consumption'[actual_kg] )
)

```

## 04 - Procurement

### Purchase Price Variance %

Purchase cost deviation relative to standard purchase cost.

Source: Original workbook.

```dax
Purchase Price Variance % =
DIVIDE (
    [Total Purchase Cost] - [Total Standard Purchase Cost],
    [Total Standard Purchase Cost]
)
```

### Supplier Purchase Contribution %

Supplier cost share relative to procurement cost with supplier filters removed.

Source: Original workbook.

```dax
Supplier Purchase Contribution % =
DIVIDE (
    [Total Purchase Cost],
    CALCULATE (
        [Total Purchase Cost],
        ALL ( 'Dim_Supplier' )
    ))
```

### Total Purchase Cost

Total actual procurement cost.

Source: Original workbook.

```dax
Total Purchase Cost =
SUM(Fact_Material_Purchase[total_purchase_cost])
```

### Total Purchased Qty Kg

Total material quantity purchased in kilograms.

Source: Original workbook.

```dax
Total Purchased Qty Kg =
SUM(Fact_Material_Purchase[quantity_kg])
```

### Total Standard Purchase Cost

Total procurement cost at standard purchase rates.

Source: Original workbook.

```dax
Total Standard Purchase Cost =
SUM( Fact_Material_Purchase[total_standard_cost])
```

### Weighted Average Purchase Price

Total purchase cost per kilogram purchased.

Source: Original workbook.

```dax
Weighted Average Purchase Price =
DIVIDE (
    [Total Purchase Cost],
    [Total Purchased Qty Kg]
)
```

## 05 - Inventory

### Average Daily Closing Stock

Average of daily closing stock totals over inventory dates.

Source: Original workbook.

```dax
Average Daily Closing Stock =
AVERAGEX (
    VALUES ( 'Fact_Daily_Operations'[date] ),
    CALCULATE ( SUM ( 'Fact_Daily_Operations'[Closing_stock] ) )
)
```

### Closing Stock Qty

Closing stock at the last inventory date in context.

Source: Original workbook.

```dax
Closing Stock Qty =
VAR LastInventoryDate =
    MAX(Fact_Daily_Operations[date])
RETURN
    CALCULATE(
        SUM(Fact_Daily_Operations[Closing_stock]),
        Dim_Date[date] = LastInventoryDate
    )
```

### Inventory Days Coverage

Closing stock divided by average daily dispatch over calendar days in context.

Source: Original workbook.

```dax
Inventory Days Coverage =
VAR TotalCalendarDays =
    COUNTROWS(Dim_Date)

VAR AvgDailyDispatch =
    DIVIDE(
        [Total Dispatch Qty],
        TotalCalendarDays
    )

RETURN
    DIVIDE(
        [Closing Stock Qty],
        AvgDailyDispatch
    )
```

### Net Inventory Movement

Closing stock minus opening stock.

Source: Original workbook.

```dax
Net Inventory Movement =
[Closing Stock Qty] - [Opening Stock Qty]
```

### Opening Stock Qty

Opening stock at the first inventory date in context.

Source: Original workbook.

```dax
Opening Stock Qty =
VAR FirstInventoryDate =
    MIN(Fact_Daily_Operations[date])
RETURN
    CALCULATE(
        SUM(Fact_Daily_Operations[Opening_stock]),
        Dim_Date[date] = FirstInventoryDate
    )
```

### Total Dispatch Qty

Total dispatched finished-goods quantity.

Source: Original workbook.

```dax
Total Dispatch Qty =
SUM ( 'Fact_Daily_Operations'[Dispatch_stock] )
```

## 06 - Customer Analytics

### Average Revenue Per Customer

Revenue per purchasing customer.

Source: Original workbook.

```dax
Average Revenue Per Customer =
DIVIDE([Total Revenue], [Total Customers])
```

### One Time Customers

Count of customers with exactly one invoice in context.

Source: Original workbook.

```dax
One Time Customers =
COUNTROWS(
    FILTER(
        VALUES(Dim_Customer[customer_id]),
        [Total Invoices] = 1
    )
)
```

### Repeat Customer Rate %

Repeat customers as a proportion of purchasing customers.

Source: Original workbook.

```dax
Repeat Customer Rate % =
DIVIDE([Repeat Customers], [Total Customers])
```

### Repeat Customers

Count of customers with at least two invoices in context.

Source: Original workbook.

```dax
Repeat Customers =
COUNTROWS(
    FILTER(
        VALUES(Dim_Customer[customer_id]),
        [Total Invoices] >= 2
    )
)
```

### Top 10 Customers Contribution %

Top-ten customer revenue as a share of revenue with customer dimension filters removed.

Source: Original workbook.

```dax
Top 10 Customers Contribution % =
VAR TOP_10_REV = [Top 10 Customers Revenue]
VAR ALL_Customer_REV =
    CALCULATE([Total Revenue], ALL(Dim_Customer))
RETURN
    DIVIDE(TOP_10_REV, ALL_Customer_REV)
```

### Top 10 Customers Revenue

Revenue from the top ten customer IDs in the sales context.

Source: Original workbook.

```dax
Top 10 Customers Revenue =
CALCULATE(
    [Total Revenue],
    TOPN(
        10,
        ALL(Fact_Sales[customer_id]),
        [Total Revenue],
        DESC,
        Fact_Sales[customer_id],
        ASC
    )
)
```

## 07 - Maintenance

### Average Downtime Per Event

Average downtime hours per maintenance event.

Source: Original workbook.

```dax
Average Downtime Per Event =
DIVIDE (
    [Total Downtime Hours],
    [Total Maintenance Events]
)

```

### Maintenance Cost Per 1000 Units

Maintenance cost per 1,000 produced units; blank under product cross-filtering.

Source: Original workbook.

```dax
Maintenance Cost Per 1000 Units =
IF(
    ISCROSSFILTERED(Dim_Product),
    BLANK(),
    DIVIDE(
        [Total Maintenance Cost],
        [Total Production Qty]
    ) * 1000
)
```

### Total Downtime Hours

Total downtime minutes converted to hours.

Source: Original workbook.

```dax
Total Downtime Hours =
DIVIDE (
    SUM ( 'Fact_Maintenance'[downtime_minutes] ),
    60
)
```

### Total Maintenance Cost

Total recorded maintenance expenditure.

Source: Original workbook.

```dax
Total Maintenance Cost =
SUM(Fact_Maintenance[cost_inr])
```

### Total Maintenance Events

Number of distinct maintenance events.

Source: Original workbook.

```dax
Total Maintenance Events =
DISTINCTCOUNT(Fact_Maintenance[maintenance_id])
```

## 08 - HR & Attendance

### Employee Attendance Rate %

Present days as a share of present plus absent days.

Source: Original workbook.

```dax
Employee Attendance Rate % =
DIVIDE(
    [Total Present Days],
    [Total Present Days] + [Total Absent Days]
)
```

### Total Absent Days

Number of attendance rows marked Absent.

Source: Original workbook.

```dax
Total Absent Days =
CALCULATE (
    COUNTROWS ( 'Fact_Attendance' ),
    'Fact_Attendance'[status] = "Absent"
)
```

### Total Employees

Number of distinct employee IDs in the employee dimension.

Source: Original workbook.

```dax
Total Employees =
DISTINCTCOUNT ( 'Dim_Employee'[employee_id] )
```

### Total Present Days

Number of attendance rows marked Present.

Source: Original workbook.

```dax
Total Present Days =
CALCULATE (
    COUNTROWS ( 'Fact_Attendance' ),
    'Fact_Attendance'[status] = "Present"
)
```

### Total Working Hours

Total recorded working hours.

Source: Original workbook.

```dax
Total Working Hours =
SUM ( 'Fact_Attendance'[hours_worked] )
```

## 09 - Time Intelligence

### MoM Revenue Change

Absolute revenue change against the previous month when available.

Source: Original workbook.

```dax
MoM Revenue Change =
VAR CurrentRevenue = [Total Revenue]
                VAR prev_month_revenue = [Previous Month Revenue]
                RETURN(
                    IF(NOT ISBLANK(prev_month_revenue),
                        CurrentRevenue-prev_month_revenue))
```

### MoM Revenue Growth %

Revenue growth relative to previous-month revenue.

Source: Original workbook.

```dax
MoM Revenue Growth % =
var Current_Revenue= [Total Revenue]
            Var Prev_month_Revenue = [Previous Month Revenue]
            RETURN(
            DIVIDE(Current_Revenue-Prev_month_Revenue,Prev_month_Revenue))
```

### Previous Month Revenue

Revenue for the month preceding the first date in context.

Source: Original workbook.

```dax
Previous Month Revenue =
CALCULATE([Total Revenue],
    PREVIOUSMONTH(Dim_Date[date])
    )
```

### Previous Year Revenue

Revenue in the equivalent prior-year date period.

Source: Original workbook.

```dax
Previous Year Revenue =
CALCULATE(
                [Total Revenue],
                SAMEPERIODLASTYEAR(Dim_Date[date])
        )
```

### Revenue FYTD

Fiscal year-to-date revenue using a March 31 year-end.

Source: Original workbook.

```dax
Revenue FYTD =
TOTALYTD([Total Revenue],Dim_Date[date],"03-31")
```

### Revenue YTD

Calendar year-to-date revenue.

Source: Original workbook.

```dax
Revenue YTD =
CALCULATE([Total Revenue],DATESYTD(Dim_Date[date]))
```

### YoY Revenue Growth %

Revenue growth relative to prior-year revenue.

Source: Original workbook.

```dax
YoY Revenue Growth % =
VAR CurrentRevenue = [Total Revenue]
        VAR Prev_year_revenue = [Previous Year Revenue]
        RETURN(
                DIVIDE(CurrentRevenue-Prev_year_revenue,Prev_year_revenue)
                )
```

## 10 - Executive KPIs

### Dynamic Reporting Period

Text label for the selected reporting date range.

Source: Original workbook.

```dax
Dynamic Reporting Period =
VAR StartDate = MIN ( 'Dim_Date'[date] )
VAR EndDate = MAX ( 'Dim_Date'[date] )
RETURN
IF (
    ISBLANK ( StartDate ) || ISBLANK ( EndDate ),
    "No Date Selected",
    IF (
        StartDate = EndDate,
        FORMAT ( StartDate, "dd MMM yyyy" ),
        FORMAT ( StartDate, "dd MMM yyyy" ) & " – " & FORMAT ( EndDate, "dd MMM yyyy" )
    )
)
```

### Material Cost to Revenue %

Material cost relative to revenue, subject to the measure's filter safeguards.

Source: Original workbook.

```dax
Material Cost to Revenue % =
VAR IncompatibleFilter =
    ISCROSSFILTERED(Dim_Customer)
        || ISCROSSFILTERED(Dim_Employee)
        || ISCROSSFILTERED(Dim_Machine)
        || ISCROSSFILTERED(Dim_Material)

VAR ActualMatCost =
    SUM(Fact_Material_Consumption[actual_cost_inr])

RETURN
    IF(
        IncompatibleFilter,
        BLANK(),
        DIVIDE(ActualMatCost, [Total Revenue])
    )
```

### Production Quality Status

Production quality status derived from rejection-rate thresholds.

Source: Original workbook.

```dax
Production Quality Status =
VAR RejRate = [Rejection Rate %]
RETURN
SWITCH (
    TRUE (),
    ISBLANK ( RejRate ), "No Data",
    RejRate <= 0.02, "Excellent",
    RejRate <= 0.03, "Good",
    RejRate <= 0.05, "Needs Attention",
    "Critical"
)
```

### Revenue Growth Status

Revenue growth status derived from the existing MoM growth measure.

Source: Original workbook.

```dax
Revenue Growth Status =
VAR Growth = [MoM Revenue Growth %]
RETURN
SWITCH (
    TRUE (),
    ISBLANK ( Growth ), "Insufficient Data",
    Growth > 0, "Growing",
    Growth < 0, "Declining",
    "Stable"
)

```

### Rolling 3 Month Revenue

Revenue across the three calendar months ending in the selected month.

Source: Original workbook.

```dax
Rolling 3 Month Revenue =
VAR EndDate =
    EOMONTH(MAX(Dim_Date[date]), 0)

VAR StartDate =
    EOMONTH(EndDate, -3) + 1

RETURN
    CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Date),
            Dim_Date[date] >= StartDate
                && Dim_Date[date] <= EndDate
        )
    )
```

### Rolling 3 Month Revenue Growth %

Growth of the latest three-month revenue window against its preceding three-month window.

Source: Original workbook.

```dax
Rolling 3 Month Revenue Growth % =
VAR EndDate =
    EOMONTH(MAX(Dim_Date[date]), 0)

VAR PriorEndDate =
    EOMONTH(EndDate, -3)

VAR PriorStartDate =
    EOMONTH(EndDate, -6) + 1

VAR FirstAvailableDate =
    CALCULATE(
        MIN(Dim_Date[date]),
        REMOVEFILTERS(Dim_Date)
    )

VAR LastAvailableDate =
    CALCULATE(
        MAX(Dim_Date[date]),
        REMOVEFILTERS(Dim_Date)
    )

VAR Current3M =
    [Rolling 3 Month Revenue]

VAR Prior3M =
    CALCULATE(
        [Total Revenue],
        FILTER(
            ALL(Dim_Date),
            Dim_Date[date] >= PriorStartDate
                && Dim_Date[date] <= PriorEndDate
        )
    )

RETURN
    IF(
        PriorStartDate < FirstAvailableDate
            || EndDate > LastAvailableDate
            || ISBLANK(Current3M)
            || ISBLANK(Prior3M),
        BLANK(),
        DIVIDE(Current3M - Prior3M, Prior3M)
    )
```

## (Unassigned)

### Latest Month Revenue Growth %

Full latest selected calendar month's revenue growth against the previous month; retains non-date filters.

Source: Original workbook.

```dax
Latest Month Revenue Growth % =
VAR LatestDate =
    MAX(Dim_Date[date])

VAR CurrentMonthStart =
    EOMONTH(LatestDate, -1) + 1

VAR CurrentMonthEnd =
    EOMONTH(LatestDate, 0)

VAR PreviousMonthStart =
    EOMONTH(LatestDate, -2) + 1

VAR PreviousMonthEnd =
    EOMONTH(LatestDate, -1)

VAR CurrentRevenue =
    CALCULATE(
        [Total Revenue],
        REMOVEFILTERS(Dim_Date),
        DATESBETWEEN(
            Dim_Date[date],
            CurrentMonthStart,
            CurrentMonthEnd
        )
    )

VAR PreviousRevenue =
    CALCULATE(
        [Total Revenue],
        REMOVEFILTERS(Dim_Date),
        DATESBETWEEN(
            Dim_Date[date],
            PreviousMonthStart,
            PreviousMonthEnd
        )
    )

RETURN
    IF(
        NOT ISBLANK(CurrentRevenue),
        DIVIDE(
            CurrentRevenue - PreviousRevenue,
            PreviousRevenue
        )
    )
```

## (Unassigned)

### Attendance Date Visibility

Flag indicating whether the selected date is no later than the latest attendance date.

Source: Original workbook.

```dax
Attendance Date Visibility =
VAR LatestDate = [Latest Attendance Date]
VAR SelectedDate = MAX(Dim_Date[date])
RETURN
    IF(
        SelectedDate <= LatestDate,
        1,
        0
    )
```

### Latest Attendance Date

Latest attendance date with date-dimension filters removed.

Source: Original workbook.

```dax
Latest Attendance Date =
CALCULATE(
    MAX(Fact_Attendance[date]),
    REMOVEFILTERS(Dim_Date)
)
```

### Latest Attendance Month Visibility

Flag indicating whether the current date falls in the latest attendance month.

Source: Original workbook.

```dax
Latest Attendance Month Visibility =
VAR LatestDate =
    [Latest Attendance Date]
VAR LatestMonthStart =
    DATE(YEAR(LatestDate), MONTH(LatestDate), 1)
VAR LatestMonthEnd =
    EOMONTH(LatestDate, 0)
VAR CurrentDate =
    MAX(Dim_Date[date])
RETURN
    IF(
        CurrentDate >= LatestMonthStart
            && CurrentDate <= LatestMonthEnd,
        1,
        0
    )
```

### Top 5 Products Revenue Contribution %

Revenue from the five highest-revenue selected products divided by revenue with product dimension filters removed.

Source: Original workbook.

```dax
Top 5 Products Revenue Contribution % =
VAR Top5Products =
    TOPN(
        5,
        ALLSELECTED(Dim_Product[product_name]),
        [Total Revenue],
        DESC
    )
VAR Top5Revenue =
    CALCULATE(
        [Total Revenue],
        Top5Products
    )
VAR OverallRevenue =
    CALCULATE(
        [Total Revenue],
        REMOVEFILTERS(Dim_Product)
    )
RETURN
    DIVIDE(Top5Revenue, OverallRevenue)

```
