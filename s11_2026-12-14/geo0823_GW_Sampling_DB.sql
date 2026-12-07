/*
  geo0823 Groundwater sampling DB – the 3NF result of the normalization exercise
  opengeo · chapter 08 Geodatabases · unit geo0820 Relational_Model · replaces the music DB (070/071/072_*music_db*.sql)

  Data: fictitious but plausible (NRW, EPSG:25832); limit values = TrinkwV drinking-water limits.
        Identical to sheet 1NF/3NF of geo0823_GW_Sampling_Normalisation.xlsx (12 samples, 23 measurements).

  Run it in YOUR OWN schema on the shared PostGIS server (database opengeo, schema s_<user>):
      psql -f geo0823_GW_Sampling_DB.sql                      (connection from PGHOST/PGUSER/... or ~/.pgpass, no password here)
      %sql -f geo0823_GW_Sampling_DB.sql                      (jupysql, after %sql postgresql://)
  It creates no database, no role and no extension, needs no superuser and contains no password.
  Unqualified names land in the first schema of your search_path (check: SHOW search_path;).
  The script is idempotent: it drops and recreates its own six tables and three views.

  Naming: relations and attributes in lowercase snake_case, as in the workbook and the slides (sample_date, not date:
          date is a type name in SQL). IDs are text ('101', 'P1'), never numbers (opengeo convention: identifiers as text).
*/

\set ON_ERROR_STOP on
BEGIN;

SELECT current_user AS connected_as, current_schema() AS creating_in;

-- ---------------------------------------------------------------- clean up (reverse order of dependencies)
DROP VIEW  IF EXISTS v_time_series, v_limit_exceedance, v_sampling_log1;
DROP TABLE IF EXISTS measurement, sample, substance, groundwater_well, groundwater_body, municipality;

-- ---------------------------------------------------------------- 3NF tables
CREATE TABLE municipality (
    municipality  text PRIMARY KEY,
    county        text NOT NULL
);
COMMENT ON TABLE municipality IS 'geo0823: municipality -> county (transitive FD removed from groundwater_well)';

CREATE TABLE groundwater_body (
    gwb_id        text PRIMARY KEY,
    gwb_name      text NOT NULL
);
COMMENT ON TABLE groundwater_body IS 'geo0823: groundwater body (Grundwasserkoerper), fictitious IDs and names';

CREATE TABLE groundwater_well (
    station_id    text PRIMARY KEY,
    station_name  text NOT NULL,
    x             numeric(10,2) NOT NULL,
    y             numeric(10,2) NOT NULL,
    municipality  text NOT NULL REFERENCES municipality,
    gwb_id        text NOT NULL REFERENCES groundwater_body,
    -- domain check: rough NRW extent in EPSG:25832 (catches swapped x/y and lon/lat in degrees)
    CONSTRAINT ck_well_nrw_extent CHECK (x BETWEEN 270000 AND 560000 AND y BETWEEN 5560000 AND 5850000)
);
COMMENT ON TABLE  groundwater_well   IS 'geo0823: groundwater monitoring well; position as x, y in EPSG:25832 (lat/lon is derived, not stored)';
COMMENT ON COLUMN groundwater_well.x IS 'easting, ETRS89 / UTM 32N (EPSG:25832), metres';
COMMENT ON COLUMN groundwater_well.y IS 'northing, ETRS89 / UTM 32N (EPSG:25832), metres';

CREATE TABLE substance (
    substance     text PRIMARY KEY,
    unit          text NOT NULL,
    limit_value   numeric CHECK (limit_value > 0)
);
COMMENT ON TABLE substance IS 'geo0823: substance -> unit, limit_value (assumption: one unit per substance; real OpenHygrisC data: unit per measurement)';

CREATE TABLE sample (
    sample_id     text PRIMARY KEY,
    sample_date   date NOT NULL,
    station_id    text NOT NULL REFERENCES groundwater_well
);
COMMENT ON TABLE sample IS 'geo0823: one sampling event at one well on one day';

CREATE TABLE measurement (
    sample_id     text NOT NULL REFERENCES sample ON DELETE CASCADE,
    substance     text NOT NULL REFERENCES substance,
    qualifier     text CHECK (qualifier IN ('<', '>')),
    value         numeric NOT NULL CHECK (value >= 0),
    PRIMARY KEY (sample_id, substance)
);
COMMENT ON TABLE  measurement           IS 'geo0823: associative entity, resolves sample m:n substance';
COMMENT ON COLUMN measurement.qualifier IS '''<'' = below detection limit, value is the limit (OpenHygrisC: grenze)';

-- ---------------------------------------------------------------- data
-- generated from sheet 1NF of geo0823_GW_Sampling_Normalisation.xlsx

INSERT INTO municipality (municipality, county) VALUES
  ('Kamp-Lintfort', 'Wesel'),
  ('Neukirchen-Vluyn', 'Wesel'),
  ('Kleve', 'Kleve');
INSERT INTO groundwater_body (gwb_id, gwb_name) VALUES
  ('GWK-A', 'Niederrhein Terrassen'),
  ('GWK-B', 'Reichswald');
INSERT INTO groundwater_well (station_id, station_name, x, y, municipality, gwb_id) VALUES
  ('101', 'Kamp-Lintfort Nord', 328954, 5709645, 'Kamp-Lintfort', 'GWK-A'),
  ('102', 'Neukirchen-Vluyn Süd', 329562, 5700830, 'Neukirchen-Vluyn', 'GWK-A'),
  ('201', 'Kleve Reichswald', 298849, 5738700, 'Kleve', 'GWK-B');
INSERT INTO substance (substance, unit, limit_value) VALUES
  ('Nitrate', 'mg/l', 50),
  ('Sulfate', 'mg/l', 250),
  ('Chloride', 'mg/l', 250),
  ('Ammonium', 'mg/l', 0.5);
INSERT INTO sample (sample_id, sample_date, station_id) VALUES
  ('P1', '2024-03-12', '101'),
  ('P2', '2024-09-17', '101'),
  ('P3', '2024-03-13', '102'),
  ('P4', '2024-03-14', '201'),
  ('P5', '2025-03-11', '101'),
  ('P6', '2025-09-16', '101'),
  ('P7', '2026-03-10', '101'),
  ('P8', '2026-09-15', '101'),
  ('P9', '2024-09-18', '102'),
  ('P10', '2025-03-12', '102'),
  ('P11', '2024-09-19', '201'),
  ('P12', '2025-03-13', '201');
INSERT INTO measurement (sample_id, substance, qualifier, value) VALUES
  ('P1', 'Nitrate', NULL, 48.2),
  ('P1', 'Sulfate', NULL, 112),
  ('P1', 'Chloride', NULL, 41),
  ('P2', 'Nitrate', NULL, 55.6),
  ('P2', 'Sulfate', NULL, 98),
  ('P3', 'Nitrate', NULL, 12.4),
  ('P3', 'Ammonium', '<', 0.05),
  ('P4', 'Nitrate', NULL, 3.1),
  ('P4', 'Sulfate', NULL, 35),
  ('P5', 'Nitrate', NULL, 51.3),
  ('P5', 'Sulfate', NULL, 105),
  ('P6', 'Nitrate', NULL, 58.9),
  ('P7', 'Nitrate', NULL, 47.5),
  ('P7', 'Sulfate', NULL, 118),
  ('P8', 'Nitrate', NULL, 53.2),
  ('P9', 'Nitrate', NULL, 14.1),
  ('P9', 'Ammonium', NULL, 0.08),
  ('P10', 'Nitrate', NULL, 11.8),
  ('P10', 'Sulfate', NULL, 64),
  ('P11', 'Nitrate', NULL, 2.7),
  ('P11', 'Sulfate', NULL, 38),
  ('P12', 'Nitrate', NULL, 3.4),
  ('P12', 'Chloride', NULL, 22);

-- ---------------------------------------------------------------- views
-- Lossless join: rebuilds the 1NF relation (sheet 1NF / 3NF_Join of the workbook)
CREATE VIEW v_sampling_log1 AS
SELECT m.sample_id, m.substance, s.sample_date, w.station_id, w.station_name, w.x, w.y,
       w.municipality, mu.county, w.gwb_id, g.gwb_name,
       m.qualifier, m.value, sub.unit, sub.limit_value
FROM measurement m
JOIN sample s            ON s.sample_id     = m.sample_id
JOIN groundwater_well w  ON w.station_id    = s.station_id
JOIN municipality mu     ON mu.municipality = w.municipality
JOIN groundwater_body g  ON g.gwb_id        = w.gwb_id
JOIN substance sub       ON sub.substance   = m.substance;

-- Measurements above the drinking-water limit ('<' values are never above it)
CREATE VIEW v_limit_exceedance AS
SELECT sample_id, sample_date, station_id, station_name, substance, value, unit, limit_value
FROM v_sampling_log1
WHERE qualifier IS NULL AND value > limit_value;

-- Time series of every substance at every well (filter with WHERE, sort with ORDER BY when you query it;
-- a view, like a relation, has no order)
CREATE VIEW v_time_series AS
SELECT s.station_id, m.substance, s.sample_date, m.qualifier, m.value, sub.unit, sub.limit_value
FROM sample s
JOIN measurement m  ON m.sample_id   = s.sample_id
JOIN substance sub  ON sub.substance = m.substance;

COMMIT;

-- ---------------------------------------------------------------- checks (expected results in the comments)
SELECT 'municipality' AS relation, count(*) FROM municipality          -- 3
UNION ALL SELECT 'groundwater_body', count(*) FROM groundwater_body    -- 2
UNION ALL SELECT 'groundwater_well', count(*) FROM groundwater_well    -- 3
UNION ALL SELECT 'substance',        count(*) FROM substance           -- 4
UNION ALL SELECT 'sample',           count(*) FROM sample              -- 12
UNION ALL SELECT 'measurement',      count(*) FROM measurement         -- 23
UNION ALL SELECT 'v_sampling_log1',  count(*) FROM v_sampling_log1;    -- 23 (lossless join)

-- Nitrate time series at well 101: 6 rows, 2024-03-12 ... 2026-09-15
-- RA: pi sample_date, qualifier, value, unit, limit_value ( sigma station_id = '101' AND substance = 'Nitrate' ( sample |x| measurement |x| substance ) )
SELECT sample_date, qualifier, value, unit, limit_value
FROM v_time_series
WHERE station_id = '101' AND substance = 'Nitrate'
ORDER BY sample_date;

-- 4 exceedances, all nitrate at well 101 (P2, P5, P6, P8)
SELECT * FROM v_limit_exceedance ORDER BY sample_date;

/* ---------------------------------------------------------------- try the constraints (each statement must FAIL)
INSERT INTO sample VALUES ('P13', '2026-10-01', '999');                     -- FK: well 999 does not exist
INSERT INTO measurement VALUES ('P1', 'Nitrate', NULL, 50.0);                -- PK: (P1, Nitrate) exists already
INSERT INTO groundwater_well VALUES ('301', 'Swapped', 5709645, 328954, 'Kleve', 'GWK-B');   -- CHECK: x/y swapped
INSERT INTO groundwater_well VALUES ('302', 'Degrees', 6.535, 51.512, 'Kleve', 'GWK-B');     -- CHECK: lon/lat, not EPSG:25832
DELETE FROM substance WHERE substance = 'Ammonium';                          -- FK: still referenced by measurements
*/

/* ---------------------------------------------------------------- outlook geo0840 (needs PostGIS in the database)
ALTER TABLE groundwater_well
  ADD COLUMN geom geometry(Point, 25832)
  GENERATED ALWAYS AS (ST_SetSRID(ST_MakePoint(x, y), 25832)) STORED;
SELECT station_id, ST_AsText(ST_Transform(geom, 4326)) AS lonlat FROM groundwater_well;   -- lat/lon derived, not stored
-- 9544 spatial variant: give municipality and groundwater_body a polygon geom and derive the assignment
-- with ST_Within instead of storing the foreign keys (spatial FD (x, y) -> municipality, gwb_id).
*/
