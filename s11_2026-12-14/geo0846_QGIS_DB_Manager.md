# geo0846 PostGIS in QGIS: connection, layers, DB Manager

**Tool:** QGIS 3.44 as database client · **Builds on:** geo0826 (service file and password file), geo0843 (spatial joins, view `v_well_derived`) · **Time:** about 25 min

Python does the work, PostGIS keeps the data, **QGIS lets you see, check and interact**. QGIS reads PostGIS tables and views directly from the server: no export, no copy. When the data in the database change, the map changes at the next redraw.

**Data:** schema `ref` of the course database: OpenHygrisC groundwater wells, groundwater bodies (3rd edition), nitrate-polluted areas (§ 13a DüV, 01/2025): © LANUK NRW; counties and municipalities (DVG1): © Geobasis NRW; all under the [Datenlizenz Deutschland – Zero – Version 2.0](https://www.govdata.de/dl-de/zero-2-0). Name the sources in every map.

## Before you start
- QGIS uses the same two files as Python (geo0826): the **service file** with the connection `opengeo` and the **password file**.
  - **JupyterHub desktop** (QGIS in the remote desktop): nothing to do, geo0826 wrote both files into your hub home folder.
  - **Your laptop:** run the first cells of `geo0826_Course_Server_Connection.ipynb` once on the laptop (§2), or create the two files by hand:
    - Windows: `%APPDATA%\postgresql\.pg_service.conf` and `%APPDATA%\postgresql\pgpass.conf`
    - macOS/Linux: `~/.pg_service.conf` and `~/.pgpass` (mode 600)
    - Content: see the example below. Restart QGIS afterwards: it reads the files at start.
- From outside the campus network: VPN first.

```
[opengeo]                                  db.eolab.de:5432:opengeo:anna_weber:YOUR_PASSWORD
host=db.eolab.de                           (one line in the password file)
port=5432
dbname=opengeo
user=anna_weber
sslmode=require
```

## Part A – Connect and add layers (10 min)
1. *Browser* panel ▸ *PostgreSQL* ▸ right-click ▸ *New Connection…*
   - *Name*: `opengeo course DB` · *Service*: `opengeo` · leave *Host*, *Port*, *Database* empty (they come from the service file).
   - *SSL mode*: `require`.
   - *Authentication*: leave *Basic* empty (the password comes from the password file). Do **not** tick *Store* – the QGIS project file would then contain your password.
   - Tick *Also list tables with no geometry*. ▸ *Test Connection* ▸ *OK*.
2. Expand the connection: you see the schemas `ref`, `s_<you>` and `public` (and, greyed or empty, the schemas you may not use).
3. Set the project CRS to EPSG:25832 (*Project ▸ Properties ▸ CRS*).
4. Drag into the map: `ref` ▸ `nrw_groundwater_body`, `nrw_nitrate_area_part`, `nrw_county`, `nrw_groundwater_well`.
   The wells layer has 84 816 points: QGIS asks the server only for the features in the current view (it sends the extent; the GiST index of geo0844 answers).
5. Symbolise the wells by `location_exact` (*Layer Properties ▸ Symbology ▸ Categorized*). Zoom in to a few hundred metres: what pattern do the anonymised wells form, and why?
6. *Identify* a well and a groundwater body. Compare the well's stored `gwb_code` with the body under it.

*Checkpoint:* four layers; anonymised wells sit on a 100 m grid (the centres of their cells).

## Part B – DB Manager: SQL window and query layers (10 min)
7. *Database ▸ DB Manager…* ▸ *PostGIS* ▸ `opengeo course DB` ▸ *SQL Window* (toolbar button or *Database ▸ SQL Window*).
8. Run the stored-vs-derived query of geo0843 §4 for county Kleve only, but **return the wells that differ** with their geometry:

```sql
SELECT w.station_id, w.gwb_code AS stored, d.gwb_code AS derived, w.geom
FROM ref.nrw_groundwater_well AS w
JOIN ref.nrw_county AS c ON c.county_id = '05154' AND ST_Within(w.geom, c.geom)
JOIN ref.nrw_groundwater_body AS d ON ST_Within(w.geom, d.geom)
WHERE d.gwb_code <> w.gwb_code;
```

9. Tick *Load as new layer* ▸ *Column(s) with unique values*: `station_id` ▸ *Geometry column*: `geom` ▸ *Layer name*: `kleve_differs` ▸ *Load*. Style the points large and red. Where are they, relative to the borders of the groundwater bodies? (geo0843 task 4.1)

## Part C – Your view from geo0843 as a layer (5 min)
10. In the *Browser*: your schema `s_<you>` ▸ *Refresh*: `v_well_derived` (county Wesel) and `v_well_derived_mine` (E4) appear as layers. Add them; QGIS asks for a key column for a view: choose `station_id`.
11. Style by `differs` (*Categorized*), add labels with `gwb_code_derived` for the differing wells only (*Rule-based labelling*, rule `"differs"`).
12. Screenshot of the map (wells of your county, groundwater bodies, the differing wells highlighted) with a source line: *Data: LANUK NRW, Geobasis NRW, dl-de/zero-2-0*.

**Hand-in (with the geo0843 exercises):** the screenshot and the SQL of your view `v_well_derived_mine`.

**Next:** [`geo0847_Edit_Share_PostGIS.md`](geo0847_Edit_Share_PostGIS.md): your own copy of the wells, edited in QGIS and shared with a classmate.

## If something goes wrong
| Message | Cause, fix |
|---|---|
| *definition of service "opengeo" not found* | service file missing or in the wrong folder, or QGIS was started before it existed: check the path, restart QGIS |
| *password authentication failed* | user name is `anna_weber` (underscore), not `anna.weber`; old password in the password file: run geo0826 §2 with `OVERWRITE = True` |
| *timeout expired* / *could not connect* | off campus without VPN |
| a view does not show up | *Refresh* the schema in the Browser; views without a geometry column appear only with *Also list tables with no geometry* |
| *permission denied* in the SQL window | you tried to write into `ref` or `public`: create your views in your own schema (unqualified `CREATE VIEW`) |

## Sources
- QGIS User Guide: [PostGIS layers](https://docs.qgis.org/latest/en/docs/user_manual/managing_data_source/opening_data.html#database-related-tools), [DB Manager](https://docs.qgis.org/latest/en/docs/user_manual/plugins/core_plugins/plugins_db_manager.html) (CC BY-SA 3.0).
- PostgreSQL: [connection service file](https://www.postgresql.org/docs/current/libpq-pgservice.html), [password file](https://www.postgresql.org/docs/current/libpq-pgpass.html).
- QGIS Training Manual: [Spatial databases – PostGIS](https://docs.qgis.org/latest/en/docs/training_manual/spatial_databases/index.html) (CC BY-SA 3.0).

*© 2026 Rolf Becker, EOLab-HSRW, CC BY-SA 4.0.*
