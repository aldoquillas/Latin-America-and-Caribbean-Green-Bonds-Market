# GBTP Green-Bond Analysis — real data pipeline

Loads the four Green Bond Transparency Platform (GBTP) export files, cleans them
with SQL, builds tidy analysis tables, and plots them in Python.

**Data source:** Green Bond Transparency Platform (greenbondtransparency.com),
free public export — covers the Latin America & Caribbean green-bond market.

## How to run (three steps)

```
python Code/load_data.py     # 1. CSVs -> SQLite (gbtp.db), runs the cleaning SQL
python Code/make_plots.py     # 2. reads the SQL tables, writes charts to Output/
```

That's it. `load_data.py` creates `gbtp.db` and the clean tables; `make_plots.py`
queries them and saves the charts.

## What each file does

```
Input/                 the four raw GBTP CSVs (bonds, tranches, allocations, measurements)
Code/build_tables.sql  cleans the raw data and builds 3 tidy tables + 4 analysis views
Code/load_data.py      loads CSVs into SQLite and runs the SQL  ("I don't have SQL" fix)
Code/make_plots.py      reads the SQL tables/views, plots with matplotlib
Output/               generated charts + gbtp.db lives in the project root
```

## The data flow

1. **Raw load** (`load_data.py`): each CSV becomes a `raw_*` table. pandas reads
   them, which correctly handles commas inside quoted issuer names — naive CSV
   splitting breaks on those.
2. **Clean in SQL** (`build_tables.sql`): builds three tidy tables —
   - `bonds` — one row per bond, with issuer types normalised into a clean set
     (Sovereign, Development Bank, Financial / Non-Financial Corporate, Local
     Government) and volume cast to a number.
   - `allocations` — one row per bond × use-of-proceeds category, disbursed USD
     summed, with a `high_impact` flag for measurable climate categories
     (renewables, energy efficiency, clean transport).
   - `impact` — measured KPI values per bond (headline indicator: tCO2e avoided),
     keeping only rows the platform marks as aggregatable.
3. **Analysis views**: `v_issuer_type`, `v_category_mix`, `v_high_impact_by_type`,
   `v_impact_efficiency` — the queries behind the four charts.
4. **Plot** (`make_plots.py`): each view is read into pandas and drawn.

## Notes & caveats

- GBTP covers Latin America & the Caribbean, so issuers are LatAm sovereigns,
  development banks, and corporates — not EIB/KfW. State this when presenting.
- Impact KPIs are issuer-self-reported; the script keeps only aggregatable rows.
- The `high_impact` category mapping is an explicit, editable judgment in the SQL.
- To refresh with a new GBTP download, replace the CSVs in `Input/` and re-run.
