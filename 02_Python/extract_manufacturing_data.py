#!/usr/bin/env python3
"""Reconstructed portfolio extractor for the synthetic KP manufacturing project.

Requires existing populated MySQL tables and the five analytical views defined
in 01_SQL/KP_Manufacturing_Analytics.sql. Performs SELECT statements only.
Run from any directory; output defaults to 03_Datasets/Processed relative to
this script's intended location (02_Python). Does not refresh Power BI.
"""
import argparse
import getpass
import os
from pathlib import Path
import sys
import tempfile

# SQL identifiers are fixed, never supplied by user input.
EXPORTS = {
    "fact_sales.csv": ("sales", "invoice_id,date,customer_id,salesperson_id,product_id,quantity,unit_price_inr,net_sales_inr", ("invoice_id",)),
    "fact_production.csv": ("vw_batch_production_cost", "*", ("batch_id",)),
    "fact_material_consumption.csv": ("vw_material_consumption", "*", ("batch_id", "material_id")),
    "fact_material_purchase.csv": ("vw_material_purchase_cost", "*", ("receipt_id",)),
    "fact_daily_operations.csv": ("vw_daily_product_operations", "*", ("date", "product_id")),
    "fact_maintenance.csv": ("maintenance", "maintenance_id,date,machine_id,maintenance_type,downtime_minutes,cost_inr", ("maintenance_id",)),
    "fact_attendance.csv": ("attendance", "date,employee_id,status,hours_worked", ("date", "employee_id")),
    "customer_rfm.csv": ("vw_customer_rfm", "*", ("customer_id",)),
}


def extract(connection, output, overwrite=False):
    """Stage and validate every dataset before publishing CSVs to output."""
    import pandas as pd

    output.mkdir(parents=True, exist_ok=True)
    existing = [name for name in EXPORTS if (output / name).exists()]
    if existing and not overwrite:
        raise FileExistsError("Output files already exist; use --overwrite only if intended: " + ", ".join(existing))
    results = {}
    with tempfile.TemporaryDirectory(prefix=".kp-export-", dir=output) as temp:
        stage = Path(temp)
        cursor = connection.cursor()
        try:
            for filename, (source, columns, keys) in EXPORTS.items():
                cursor.execute(f"SELECT {columns} FROM `{source}`")
                frame = pd.DataFrame(cursor.fetchall(), columns=cursor.column_names)
                if frame.empty:
                    raise ValueError(f"{source}: no rows returned")
                if frame[list(keys)].isna().any().any() or frame.duplicated(list(keys)).any():
                    raise ValueError(f"{source}: null or duplicate keys at expected grain {keys}")
                frame.to_csv(stage / filename, index=False, encoding="utf-8")
                results[filename] = len(frame)
        finally:
            cursor.close()
        # All extractions passed; publish the staged files. Each replacement is atomic.
        for filename in EXPORTS:
            (stage / filename).replace(output / filename)
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--host", default=os.getenv("DB_HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int, default=os.getenv("DB_PORT", "3306"))
    parser.add_argument("--user", default=os.getenv("DB_USER"))
    parser.add_argument("--database", default=os.getenv("DB_NAME"))
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parent.parent / "03_Datasets" / "Processed")
    parser.add_argument("--overwrite", action="store_true", help="Allow replacement of existing exports")
    args = parser.parse_args()
    user = args.user or input("MySQL username: ").strip()
    database = args.database or input("MySQL database name: ").strip()
    if not user or not database:
        parser.error("A username and database name are required.")
    password = os.getenv("DB_PASSWORD")
    if password is None:
        password = getpass.getpass("MySQL password (hidden): ")
    connection = None
    try:
        import mysql.connector
        connection = mysql.connector.connect(host=args.host, port=args.port, user=user,
                                             password=password, database=database,
                                             connection_timeout=15, autocommit=False)
        connection.start_transaction(consistent_snapshot=True, readonly=True, isolation_level="REPEATABLE READ")
        counts = extract(connection, args.output.resolve(), args.overwrite)
        for name, count in counts.items():
            print(f"{name}: {count:,} rows")
        print(f"Export complete: {len(counts)} CSV files in {args.output.resolve()}")
        return 0
    except Exception as exc:
        print(f"Export failed ({type(exc).__name__}): {exc}", file=sys.stderr)
        return 1
    finally:
        if connection is not None:
            connection.close()


if __name__ == "__main__":
    sys.exit(main())
