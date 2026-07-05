import sqlite3
import pandas as pd
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "Input"
DB   = ROOT / "Database" /"gbtp.db"
SQL  = ROOT / "Code" / "build_tables.sql"

# Input data 
RAW_TABLES = {
    "bonds.csv":        "raw_bonds",
    "tranches.csv":     "raw_tranches",
    "allocations.csv":  "raw_allocations",
    "measurements.csv": "raw_measurements",
}


def main():
    con = sqlite3.connect(DB)

    # Loading input files 
    for csv_name, table in RAW_TABLES.items():
        path = DATA / csv_name
        df = pd.read_csv(path, dtype=str, keep_default_na=False)
        # tidy column names: strip whitespace
        df.columns = [c.strip() for c in df.columns]
        df.to_sql(table, con, if_exists="replace", index=False)
        print(f"loaded {csv_name:18s} -> {table:18s} ({len(df):5d} rows)")

    # Table-building SQL
    sql_script = SQL.read_text()
    con.executescript(sql_script)
    con.commit()

    # 3) DB check
    cur = con.cursor()
    for t in ("bonds", "allocations", "impact"):
        n = cur.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
        print(f"  built table {t:12s}: {n} rows")

    con.close()
    print(f"\nDatabase ready: {DB}")
    print("You can now run make_plots.py, or open gbtp.db in any SQLite browser.")


if __name__ == "__main__":
    main()
