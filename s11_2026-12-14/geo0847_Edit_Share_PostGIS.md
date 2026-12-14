# geo0847 Your own geodata in PostGIS: edit in QGIS, share with classmates

**Tool:** QGIS 3.44 + course database · **Builds on:** geo0826 (connection files), geo0843 (stored vs derived groundwater body), geo0846 (QGIS connection) · **Time:** about 30 min, part C in pairs

Python does the work, **PostGIS keeps the data**, QGIS lets you see, check and interact. In geo0846 QGIS only *read* the server. Now you keep your own copy of the groundwater wells in your schema `s_<you>` and edit it in QGIS: add wells, move them, comment on them. Then you let a classmate edit the same table, and both of you see each other's changes.

**Data:** OpenHygrisC groundwater wells and groundwater bodies (3rd edition) © LANUK NRW; municipalities (DVG1) © Geobasis NRW; all under the [Datenlizenz Deutschland – Zero – Version 2.0](https://www.govdata.de/dl-de/zero-2-0). Name the sources in every map.

## Before you start: connect QGIS to the course database

You need the connection `opengeo course DB` from **geo0846 Part A** ([`geo0846_QGIS_DB_Manager.md`](geo0846_QGIS_DB_Manager.md)). In short:

1. The **service file** and the **password file** from geo0826 ([`geo0826_Course_Server_Connection.ipynb`](geo0826_Course_Server_Connection.ipynb), §2) must exist: in your hub home folder (QGIS on the hub desktop) or on your laptop (Windows: `%APPDATA%\postgresql\.pg_service.conf` and `%APPDATA%\postgresql\pgpass.conf`; macOS/Linux: `~/.pg_service.conf` and `~/.pgpass`). Restart QGIS after creating them.
2. *Browser* ▸ *PostgreSQL* ▸ *New Connection…* ▸ *Service* `opengeo`, *SSL mode* `require`, no password in QGIS (never tick *Store*), tick *Also list tables with no geometry*.
3. Off campus: VPN first.

Your database user is your hub name with `_` instead of `.` (`anna.weber` → `anna_weber`), and your schema is `s_anna_weber`.

## What is in schema `ref`

`ref` holds the reference data for the whole course. Everyone may read it, nobody but the teachers may change it. That is why you edit a *copy* in your own schema.

| Table | Rows | What one row is | Where it is used |
|---|---|---|---|
| `nrw_groundwater_well` | 84 816 | an OpenHygrisC groundwater well (7146 exact, the rest anonymised to 100 m cells) | geo0841 §5, geo0843, geo0844, geo0846 |
| `nrw_groundwater_body` | 275 | a groundwater body (EU Water Framework Directive) | geo0843 (stored vs derived), geo0846 |
| `nrw_nitrate_area` / `nrw_nitrate_area_part` | 1 / 1722 | the nitrate-polluted area (§ 13a DüV) / its `ST_Subdivide` parts | geo0843, geo0844 |
| `nrw_county` / `nrw_municipality` | 53 / 396 | a county / a municipality (DVG1) | geo0843 exercises |

Material on `ref`:
- [`geo0841_Geometry_SRID.ipynb`](geo0841_Geometry_SRID.ipynb) §5: first look at `ref` (extent, outliers, area attribute vs geometry).
- [`geo0843_Spatial_Joins.ipynb`](geo0843_Spatial_Joins.ipynb): spatial joins on `ref`, the *stored vs derived* groundwater body, why anonymised wells sit on a grid.
- [`geo0844_Spatial_Index_Explain.ipynb`](geo0844_Spatial_Index_Explain.ipynb): why QGIS can draw 84 816 wells fast (GiST index).
- [`geo0846_QGIS_DB_Manager.md`](geo0846_QGIS_DB_Manager.md): `ref` layers and query layers in QGIS.
- In the database itself: `TABLE ref.v_load_report;` (rows, bad geometries, description per table) and the comments on every table and column (QGIS: *Layer Properties ▸ Information*; SQL: `SELECT obj_description('ref.nrw_groundwater_well'::regclass);`).
- Original sources: [OpenHygrisC](https://www.opengeodata.nrw.de/produkte/umwelt_klima/wasser/grundwasser/hygrisc/), [groundwater bodies](https://www.opengeodata.nrw.de/produkte/umwelt_klima/wasser/wrrl/gw_koerper_3e/), [DVG1](https://www.opengeodata.nrw.de/produkte/geobasis/vkg/dvg/dvg1/).

## Part A – Your working copy (5 min)

[`geo0847_GW_Station_Edit.sql`](geo0847_GW_Station_Edit.sql) creates three objects in your schema:

- **`gw_station`**: the wells of one municipality (default: Kamp-Lintfort, `05170024`; change the key in the file for another one). The table has a key column `fid`, which QGIS needs for editing.
- **A trigger** that runs on every insert and update: it recomputes `x`/`y` from the geometry and fills `edited_by`/`edited_at`. It runs no matter who edits or from where (QGIS, Python, SQL).
- **`v_gw_station_check`**: a view comparing the stored groundwater body with the one derived from the position (geo0843).

1. Run the file once. On the hub, in a notebook cell next to the file:

```python
import psycopg
with psycopg.connect(service="opengeo") as conn:
    conn.execute(open("geo0847_GW_Station_Edit.sql").read())
    print(conn.execute("SELECT count(*) FROM gw_station").fetchone())
```

   Alternatively, paste it into the pgAdmin query tool and press *Execute script*.
2. In the QGIS *Browser*: `s_<you>` ▸ *Refresh*. Add `gw_station` and `v_gw_station_check` (key column: `fid`) together with `ref.nrw_groundwater_body` as background. Project CRS EPSG:25832.

*Checkpoint:* the layer `gw_station` shows the wells of your municipality, and `differing` printed by the script is (almost) 0.

## Part B – Edit in QGIS (10 min)

3. Select `gw_station` ▸ *Toggle Editing* (pencil).
4. **Move** a well: *Vertex Tool*, drag the point across the border into the neighbouring groundwater body. **Add** a point: *Add Point Feature*, click into the map, leave `fid` as it is (*Autogenerate*), enter a `station_name` and a `note`. **Change** an attribute in the attribute table (`note`).
5. *Save Layer Edits*. Nothing reaches the server before this step.
6. *Identify* the moved well: `x`, `y`, `edited_by` and `edited_at` were set by the trigger. Refresh the map (F5). In `v_gw_station_check`, the moved well now has `differs = true`, because the stored code no longer matches its position. For your new point, `differs` is empty (NULL): nothing was stored, so there is nothing to compare.

*Question:* `gwb_code` is stored, `gwb_derived` is computed. Which one is right after a move? What would you have to change so that the table can never contradict itself? (geo0823: stored vs derived attribute.)

## Part C – Share with a classmate (10 min, in pairs)

Your schema is yours: by default only you and the teachers can see what is inside. As owner you decide who else may. Work in pairs: A shares, B edits, then swap.

7. **A** grants rights. Run these lines in the *DB Manager SQL window* (one block is fine) or in a notebook cell, with your own schema and B's user name:

```sql
GRANT USAGE ON SCHEMA s_anna_weber TO ben_mueller;                  -- B may look into the schema
GRANT SELECT, INSERT, UPDATE, DELETE ON gw_station TO ben_mueller;  -- ... and edit the table
GRANT SELECT ON v_gw_station_check TO ben_mueller;                  -- ... and read the check view
```

   Read-only for the whole course instead: grant to the course role `c_iecs9544`, which every course member belongs to: `GRANT USAGE ON SCHEMA s_anna_weber TO c_iecs9544; GRANT SELECT ON v_gw_station_check TO c_iecs9544;`.
8. **B**: *Browser* ▸ the connection ▸ *Refresh*: schema `s_anna_weber` now appears. Add `gw_station` from there, toggle editing, move one point, add one, *Save Layer Edits*.
9. **A**: refresh (F5). B's edits are there, with `edited_by = ben_mueller`. To see changes without pressing F5: *Layer Properties ▸ Rendering ▸ Refresh layer on notification*. The trigger sends a notification on channel `qgis`, so QGIS redraws as soon as the other person saves.
10. **A** checks and revokes:

```sql
SELECT grantee, table_name, string_agg(privilege_type, ', ') AS privileges
FROM information_schema.role_table_grants
WHERE table_schema = current_schema() AND grantee <> current_user
GROUP BY grantee, table_name;                         -- opengeo_teachers is always listed

REVOKE ALL ON gw_station, v_gw_station_check FROM ben_mueller;
REVOKE USAGE ON SCHEMA s_anna_weber FROM ben_mueller;
```

**What B can and cannot do** (tested): B can read, insert, update and delete rows. B cannot change the table structure (`ALTER`), cannot drop it, cannot create tables in your schema, and cannot pass the rights on to a third person. Someone without a grant gets *permission denied for schema*.

Who is in the course (to find the right user name):

```sql
SELECT r.rolname FROM pg_auth_members AS m JOIN pg_roles AS r ON r.oid = m.member
WHERE m.roleid = 'c_iecs9544'::regrole ORDER BY 1;
```

**Hand-in (with the geo0843 exercises):** a map of `v_gw_station_check` showing your own and your partner's edits: symbology *Categorized* by `differs`, labels with `edited_by` for edited wells only (*Rule-based labelling*, rule `"edited_by" IS NOT NULL`), the groundwater bodies, a source line *Data: LANUK NRW, Geobasis NRW, dl-de/zero-2-0*. If part C did not fit into the session, do it at home with your partner: it works from anywhere with VPN.

## Good to know

- **Rights add up.** If you gave the course read access *and* B edit rights, revoking B's grants leaves B with what the course has. To lock B out completely, revoke the course grants too.
- **Last save wins.** QGIS keeps your edits locally until *Save Layer Edits*, then writes them row by row. If you both move the same point, the later save wins, without a warning. Agree who edits what, or check `edited_by`/`edited_at` afterwards.
- **Keep the default transaction mode** (*Project ▸ Properties ▸ Data Sources ▸ Transaction mode*: *Local Edit Buffer*). The other modes keep a transaction open on the server while you are editing. The course server ends idle transactions after 30 min, so you would lose your edits.
- **Running the SQL file again deletes everything**: your edits, your partner's edits and all grants. Back up first, e.g. `CREATE TABLE gw_station_backup AS TABLE gw_station;`.
- **Object names are visible to everyone in the course** (catalog), data only to those you granted access. Do not grant to `PUBLIC`.
- **For the project**, use your group schema `g_<team>` (on request) instead of grants between private schemas: all members can create and edit tables there (`SET ROLE g_<team>;` before `CREATE TABLE`).
- Teachers can always read your schema (marking, help), but cannot edit it.

## If something goes wrong

| Message / symptom | Cause, fix |
|---|---|
| pencil greyed out, or *Save Layer Edits* fails | you are editing the view (edit the table `gw_station`), or you have only `SELECT` (ask the owner for `INSERT, UPDATE, DELETE`) |
| *permission denied for schema s_…* | the owner has not granted `USAGE` on the schema (step 7, first line) |
| *permission denied for table gw_station* | schema `USAGE` granted, but no right on the table |
| classmate's schema does not show up | *Refresh* the connection in the Browser after the grant |
| *duplicate key value violates unique constraint "gw_station_station_id_key"* | you typed a `station_id` that exists already: leave it empty for new points |
| moved point keeps old `x`/`y` in the attribute table | values are set on the server at save: refresh (F5) or reopen the attribute table |
| edits gone after a while, *terminating connection due to idle-in-transaction timeout* | transaction mode other than *Local Edit Buffer* (see above) |

## Sources
- PostgreSQL: [privileges](https://www.postgresql.org/docs/current/ddl-priv.html), [GRANT](https://www.postgresql.org/docs/current/sql-grant.html), [schemas](https://www.postgresql.org/docs/current/ddl-schemas.html), [triggers](https://www.postgresql.org/docs/current/plpgsql-trigger.html), [NOTIFY](https://www.postgresql.org/docs/current/sql-notify.html).
- QGIS User Guide: [editing](https://docs.qgis.org/latest/en/docs/user_manual/working_with_vector/editing_geometry_attributes.html), [PostGIS layers](https://docs.qgis.org/latest/en/docs/user_manual/managing_data_source/opening_data.html#database-related-tools) (CC BY-SA 3.0).

*© 2026 Rolf Becker, EOLab-HSRW, CC BY-SA 4.0.*
