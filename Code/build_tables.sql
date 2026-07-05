DROP TABLE IF EXISTS bonds;
CREATE TABLE bonds AS
SELECT
    Handle                                   AS bond_id,
    ISIN                                     AS isin,
    Name                                     AS bond_name,
    "Issuer name"                            AS issuer_name,
    CASE
        WHEN "Issuer type" LIKE '%Development Bank%'   THEN 'Development Bank'
        WHEN "Issuer type" LIKE '%Sovereign%'          THEN 'Sovereign'
        WHEN "Issuer type" LIKE '%Local government%'   THEN 'Local Government'
        WHEN "Issuer type" LIKE '%Financial Corporate%'
             AND "Issuer type" NOT LIKE '%Non-Financial%' THEN 'Financial Corporate'
        WHEN "Issuer type" LIKE '%Non-Financial%'      THEN 'Non-Financial Corporate'
        ELSE 'Other / Unclassified'
    END                                       AS issuer_type,
    "Issuer jurisdiction"                     AS country,
    CAST(NULLIF(TRIM("Volume in USD"), '') AS REAL) AS volume_usd
FROM raw_bonds
WHERE Handle IS NOT NULL AND TRIM(Handle) <> '';

DROP TABLE IF EXISTS allocations;
CREATE TABLE allocations AS
SELECT
    bond_handle                               AS bond_id,
    category                                  AS category,
    subcategory                               AS subcategory,
    CASE
        WHEN category LIKE '%Renewable%'
          OR category LIKE '%Energy%'
          OR category LIKE '%Transport%'
          OR category LIKE '%Building%'            THEN 'Climate change mitigation'
        WHEN category LIKE '%adaptation%'          THEN 'Climate change adaptation'
        WHEN category LIKE '%Water%'               THEN 'Water & marine resources'
        WHEN category LIKE '%Waste%'
          OR category LIKE '%circular%'
          OR category LIKE '%Eco-efficient%'       THEN 'Circular economy'
        WHEN category LIKE '%Pollution%'           THEN 'Pollution prevention & control'
        WHEN category LIKE '%Land%'
          OR category LIKE '%biodiversity%'
          OR category LIKE '%Environmental management%' THEN 'Biodiversity & ecosystems'
        ELSE 'Unmapped / Other'
    END                                       AS taxonomy_objective,
    CAST(NULLIF(TRIM(disbursed_usd), '') AS REAL) AS disbursed_usd
FROM raw_allocations
WHERE bond_handle IS NOT NULL AND TRIM(bond_handle) <> '';

DROP TABLE IF EXISTS impact;
CREATE TABLE impact AS
SELECT
    "Bond handle"                             AS bond_id,
    Indicator                                 AS indicator,
    Unit                                      AS unit,
    "Can be aggregated"                       AS can_aggregate,
    CAST(NULLIF(TRIM("Measured value"), '') AS REAL) AS measured_value
FROM raw_measurements
WHERE "Bond handle" IS NOT NULL AND TRIM("Bond handle") <> '';

DROP VIEW IF EXISTS v_issuer_type;
CREATE VIEW v_issuer_type AS
SELECT issuer_type, COUNT(*) AS n_bonds, ROUND(SUM(volume_usd)/1e9, 2) AS volume_usd_bn
FROM bonds GROUP BY issuer_type ORDER BY volume_usd_bn DESC;

DROP VIEW IF EXISTS v_category_asis;
CREATE VIEW v_category_asis AS
SELECT category, ROUND(SUM(disbursed_usd)/1e9, 3) AS disbursed_usd_bn, COUNT(DISTINCT bond_id) AS n_bonds
FROM allocations WHERE disbursed_usd IS NOT NULL GROUP BY category ORDER BY disbursed_usd_bn DESC;

DROP VIEW IF EXISTS v_taxonomy_objective;
CREATE VIEW v_taxonomy_objective AS
SELECT taxonomy_objective, ROUND(SUM(disbursed_usd)/1e9, 3) AS disbursed_usd_bn, COUNT(DISTINCT bond_id) AS n_bonds
FROM allocations WHERE disbursed_usd IS NOT NULL GROUP BY taxonomy_objective ORDER BY disbursed_usd_bn DESC;

DROP VIEW IF EXISTS v_impact_inventory;
CREATE VIEW v_impact_inventory AS
SELECT indicator, unit, COUNT(DISTINCT bond_id) AS n_bonds_reporting,
       SUM(CASE WHEN measured_value IS NOT NULL THEN 1 ELSE 0 END) AS n_measurements
FROM impact GROUP BY indicator, unit ORDER BY n_bonds_reporting DESC;

DROP VIEW IF EXISTS v_transparency;
CREATE VIEW v_transparency AS
WITH rep AS (SELECT DISTINCT bond_id FROM impact WHERE measured_value IS NOT NULL),
alloc AS (SELECT DISTINCT bond_id FROM allocations WHERE disbursed_usd IS NOT NULL)
SELECT b.issuer_type, COUNT(*) AS n_bonds,
       ROUND(100.0 * SUM(CASE WHEN r.bond_id IS NOT NULL THEN 1 ELSE 0 END)/COUNT(*), 1) AS pct_reporting_impact,
       ROUND(100.0 * SUM(CASE WHEN a.bond_id IS NOT NULL THEN 1 ELSE 0 END)/COUNT(*), 1) AS pct_reporting_allocation
FROM bonds b
LEFT JOIN rep r ON r.bond_id = b.bond_id
LEFT JOIN alloc a ON a.bond_id = b.bond_id
GROUP BY b.issuer_type ORDER BY pct_reporting_impact DESC;

DROP VIEW IF EXISTS v_example_co2;
CREATE VIEW v_example_co2 AS
SELECT b.issuer_type, COUNT(DISTINCT b.bond_id) AS n_bonds, ROUND(SUM(i.measured_value), 0) AS tco2e_avoided_total
FROM bonds b JOIN impact i ON i.bond_id = b.bond_id
WHERE i.indicator = 'tCO2e avoided' AND i.measured_value IS NOT NULL
GROUP BY b.issuer_type ORDER BY tco2e_avoided_total DESC;
