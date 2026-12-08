# geo0827 Your own PostgreSQL/PostGIS server

**Tool:** Docker (main route) or a native installation (fallback), psql, QGIS · **Builds on:** geo0826 (account on the course server), geo0825 and geo0823 (your tables), geo0841–0843 (PostGIS) · **Time:** about 45 min (plus the download of the image) · **Where:** your laptop (the JupyterHub has no Docker)

On the course server somebody else did the administration: installing the server, creating your role and your schema, enabling PostGIS, deciding who may connect from where, making backups. You could not even try: `CREATE DATABASE`, `CREATE EXTENSION` and `SET ROLE` were refused (geo0826 §5). On your own server **you are the superuser**. In this activity you

1. run PostgreSQL 16 + PostGIS 3.4 on your laptop – **the same versions as the course server**,
2. create a role and a database and enable PostGIS,
3. change who may connect (`pg_hba.conf`) and test it,
4. copy your schema from the course server into your server (dump and restore),
5. run the geo0823 script and connect QGIS.

Afterwards you have a server for your project and your thesis, independent of the course server, and a copy of your work that stays when your course account is deleted at the end of the semester.

**Hand-in:** (a) a QGIS screenshot with layers or tables from **your own** server (database `mydb`), (b) three sentences: which `pg_hba.conf` line you changed, what it does, and how you tested it.

---

## Part A – Start the server with Docker (10 min + download)

1. Install **Docker Desktop** (Windows, macOS) or Docker Engine (Linux): [docs.docker.com/get-docker](https://docs.docker.com/get-docker/). Windows: accept the WSL 2 back end when asked; restart. Check in a terminal (PowerShell, macOS/Linux terminal):
   ```
   docker run --rm hello-world
   ```
   In **Git Bash** on Windows, interactive commands (`docker exec -it …`) need `winpty` in front (`winpty docker exec -it …`), or use PowerShell.
2. Start the server. Choose your own superuser password instead of `CHANGE_ME` (it stays on your laptop). Port 5433 on your laptop, so that it does not clash with a native PostgreSQL on 5432; `127.0.0.1` = reachable only from your laptop:
   ```
   docker run -d --name mypostgis -e POSTGRES_PASSWORD=CHANGE_ME -p 127.0.0.1:5433:5432 -v mypgdata:/var/lib/postgresql/data postgis/postgis:16-3.4
   ```
   - `-d` runs it in the background, `--name` gives the container a name, `-v mypgdata:…` keeps the data in a Docker *volume*: it survives `docker stop` / `docker rm`.
   - The first start downloads about 200 MB.
3. Check: `docker ps` lists `mypostgis` with status *Up*; `docker logs mypostgis` ends with *database system is ready to accept connections*.
4. Open psql **inside** the container as the superuser `postgres` (via the local socket, no password needed there):
   ```
   docker exec -it mypostgis psql -U postgres
   ```
   ```sql
   SELECT version();
   SELECT postgis_full_version();      -- the image has PostGIS in database "postgres" already
   \l                                  -- databases
   \du                                 -- roles: only postgres so far
   ```

*Stop / start later:* `docker stop mypostgis`, `docker start mypostgis`. *Remove everything:* `docker rm -f mypostgis` and `docker volume rm mypgdata`.

## Part B – Role, database, PostGIS (5 min)
In the psql session of step 4 (as `postgres`). Use **your own** role name and password:

```sql
CREATE ROLE me LOGIN PASSWORD 'my-own-password';
CREATE DATABASE mydb OWNER me;
\c mydb
CREATE EXTENSION postgis;           -- on the course server this was refused; here you are superuser
SELECT postgis_lib_version();
\q
```

- `me` owns `mydb`, so `me` may create tables in its schema `public`.
- On the course server the same three steps were done by the admin for you, plus a schema `s_<you>` and the privileges (`infra/postgis/ADMIN_GUIDE.md` shows the SQL). Compare with geo0826 §5: which of the four forbidden actions could you do now?

## Part C – Who may connect: `pg_hba.conf` (10 min)
PostgreSQL decides with the file `pg_hba.conf` (*host-based authentication*) **who** may connect **to which database** **from where** and **how** (password, certificate, reject). The first matching line wins.

1. Where is the file, and what does it say?
   ```
   docker exec mypostgis psql -U postgres -c "SHOW hba_file;"
   docker exec mypostgis psql -U postgres -c "SELECT line_number, type, database, user_name, address, auth_method FROM pg_hba_file_rules;"
   ```
   The lines from `initdb` trust every connection from inside the container (`local`, `127.0.0.1/32`, `::1/128`: no password). The image adds a last line `host all all all scram-sha-256`: **every** role may connect to **every** database from **anywhere else** with a password – including the superuser `postgres`.
2. Try it with a real network connection (to the container's own network address, so the `127.0.0.1` lines do not apply) – this works, but should it?
   ```
   docker exec -it mypostgis bash -c 'psql "host=$(hostname -i) user=postgres dbname=postgres"'
   ```
   It asks for the `POSTGRES_PASSWORD` of Part A. (QGIS with user `postgres` on `localhost:5433` would work too.)
3. **Change it** like the course server: network access only for `me` to `mydb`, everything else rejected; `postgres` only from inside the container. Replace the last line (the path is the one `SHOW hba_file` printed):
   ```
   docker exec mypostgis sed -i "s/^host all all all scram-sha-256$/host mydb me all scram-sha-256\nhost all all all reject/" /var/lib/postgresql/data/pg_hba.conf
   docker exec mypostgis psql -U postgres -c "SELECT pg_reload_conf();"
   docker exec mypostgis psql -U postgres -c "SELECT line_number, type, database, user_name, address, auth_method, error FROM pg_hba_file_rules;"
   ```
   The `error` column must be empty. `pg_reload_conf()` applies the file without a restart.
4. **Test** (write down the results for the hand-in):
   ```
   docker exec -it mypostgis bash -c 'psql "host=$(hostname -i) user=postgres dbname=postgres"'   # rejected
   docker exec -it mypostgis bash -c 'psql "host=$(hostname -i) user=me dbname=mydb"'             # password, works
   docker exec -it mypostgis bash -c 'psql "host=$(hostname -i) user=me dbname=postgres"'         # rejected
   docker exec -it mypostgis psql -U postgres -c "SELECT 1;"                                      # socket: still works
   ```
   *pg_hba.conf rejects connection for host …* is the expected message for the rejected ones.
5. Why does a container not see your laptop as `127.0.0.1`? Docker forwards the port; inside the container the connection comes from the Docker network (e.g. `172.17.0.1`). An address filter like `127.0.0.1/32` would lock you out. The course server is a Docker container too, so the same applies there: an address filter belongs in front of the container (host firewall), not into `pg_hba.conf`.

**Course server comparison:** `hostssl` instead of `host` (TLS required), `+opengeo_users` (members of a group role) instead of one role, `postgres` only `local` (socket), and no `trust` lines at all.

## Part D – Your schema from the course server (10 min)
`pg_dump` writes a schema into one file, `pg_restore` reads it into another database. The client must be at least as new as the server (16): use the one **inside the container**, which is 16 as well.

1. Dump your schema from the course server (on campus or with VPN; it asks for your **course** password; replace `anna_weber` by your role):
   ```
   docker exec -it mypostgis pg_dump "host=db.eolab.de port=5432 dbname=opengeo user=anna_weber sslmode=require" -n s_anna_weber -Fc -f /tmp/s_anna_weber.dump
   ```
   `-n` = one schema, `-Fc` = custom format (compressed, for `pg_restore`). The file is inside the container; keep a copy on your laptop: `docker cp mypostgis:/tmp/s_anna_weber.dump .`
   *No access to the course server any more?* Ask your teacher for the dump of your schema (they make one for everybody at the end of the semester).
2. Restore it into `mydb`, owned by `me`:
   ```
   docker exec mypostgis pg_restore -U postgres -d mydb --no-owner --no-privileges --role=me /tmp/s_anna_weber.dump
   ```
   - `--no-owner --role=me`: all objects belong to `me` (your course role does not exist here).
   - `--no-privileges`: no `GRANT`s of the course server (role `opengeo_teachers` does not exist here).
3. **Expected:** a few *errors ignored on restore*: your views on `ref.nrw_…` (e.g. `v_well_derived` from geo0843) cannot be created, because the reference data are not in your copy. Everything else is there. Check:
   ```
   docker exec mypostgis psql -U postgres -d mydb -c "SELECT table_name, table_type FROM information_schema.tables WHERE table_schema = 's_anna_weber' ORDER BY 2, 1;"
   docker exec mypostgis psql -U postgres -d mydb -c "SELECT count(*) FROM s_anna_weber.measurement;"     -- 23
   ```
   Why exactly those errors? Explain in one sentence (the dump contains your schema, not what it depends on).

## Part E – geo0823 again and QGIS (10 min)
1. Run the geo0823 script as `me` into `mydb` (from the folder with `geo0823_GW_Sampling_DB.sql`; it creates no role, database or extension and needs no superuser):
   ```
   docker exec -i mypostgis psql -U me -d mydb < geo0823_GW_Sampling_DB.sql
   ```
   The tables land in `public` (search path `"$user", public` and there is no schema `me`). Expected last output: the 4 limit exceedances P2, P5, P6, P8.
2. **QGIS:** *Browser ▸ PostgreSQL ▸ New Connection…* · *Name* `mydb local` · *Host* `localhost` · *Port* `5433` · *Database* `mydb` · *SSL mode* `disable` (the container has no certificate – fine on your own laptop, never on a server) · *Authentication* ▸ *Basic*: user `me`, password, **do not tick Store** ▸ *Test Connection*.
   Or add a second section to your service file (geo0826) and use *Service* `mydb`:
   ```
   [mydb]
   host=localhost
   port=5433
   dbname=mydb
   user=me
   sslmode=disable
   ```
   plus the line `localhost:5433:mydb:me:my-own-password` in your password file.
3. Add `s_anna_weber.groundwater_well` (it has the generated `geom` column of geo0841 if you did §5 there) or open *Database ▸ DB Manager…* and look at the tables of both schemas. Screenshot for the hand-in.

---

## Fallback: native installation (no Docker)
| System | Install | `pg_hba.conf` | psql / pg_dump |
|---|---|---|---|
| Windows | [EDB installer](https://www.postgresql.org/download/windows/) PostgreSQL 16, then **Stack Builder** ▸ *Spatial Extensions* ▸ PostGIS 3.4 bundle | `C:\Program Files\PostgreSQL\16\data\pg_hba.conf` (edit as administrator) | *SQL Shell (psql)* in the start menu; `C:\Program Files\PostgreSQL\16\bin\` |
| macOS | [Postgres.app](https://postgresapp.com) (choose PostgreSQL 16; PostGIS included) | `SHOW hba_file;` | `/Applications/Postgres.app/Contents/Versions/latest/bin/` |
| Linux (Debian/Ubuntu) | [PGDG apt repository](https://www.postgresql.org/download/linux/), `apt install postgresql-16 postgresql-16-postgis-3` | `/etc/postgresql/16/main/pg_hba.conf` | `sudo -u postgres psql` |

The native server listens on port **5432** (not 5433) and the superuser works with a password you set in the installer. Parts B–E are the same, without `docker exec mypostgis`: run `psql -U postgres`, `pg_dump …`, `pg_restore …` directly (as administrator / `sudo -u postgres` where needed). Reload after a `pg_hba.conf` change: `SELECT pg_reload_conf();`.

## If something goes wrong
| Message | Cause, fix |
|---|---|
| *docker: command not found* / *Cannot connect to the Docker daemon* | Docker Desktop not running: start it, wait for the whale icon |
| *port is already allocated* | another server on 5433: choose another port (`-p 127.0.0.1:5434:5432`) |
| *the input device is not a TTY* (Git Bash) | `winpty docker exec -it …`, or PowerShell |
| *server version mismatch* in `pg_dump` | you used an older pg_dump on your laptop: use the one in the container (Part D) |
| *could not translate host name "db.eolab.de"* / timeout in Part D | off campus without VPN |
| *pg_hba.conf rejects connection* for `me` | the `sed` did not match (check `pg_hba_file_rules`), or you connected to database `postgres` |
| QGIS: *SSL is not enabled on the server* | *SSL mode* `disable` for the local container |
| `CREATE EXTENSION postgis` fails natively | PostGIS not installed: Stack Builder (Windows) or the `postgis` package |

## Sources
- PostgreSQL documentation: [Client authentication, pg_hba.conf](https://www.postgresql.org/docs/current/auth-pg-hba-conf.html), [pg_dump](https://www.postgresql.org/docs/current/app-pgdump.html), [pg_restore](https://www.postgresql.org/docs/current/app-pgrestore.html), [Database roles](https://www.postgresql.org/docs/current/user-manag.html).
- Docker Hub: [postgis/postgis](https://hub.docker.com/r/postgis/postgis) image (PostgreSQL 16 + PostGIS 3.4, the versions of the course server); Docker docs: [Get started](https://docs.docker.com/get-started/).
- PostGIS: [Installation](https://postgis.net/documentation/getting_started/).
- Software Carpentry: [The Unix Shell](https://swcarpentry.github.io/shell-novice/) (CC BY 4.0), if the terminal is new to you.

*© 2026 Rolf Becker, EOLab-HSRW, CC BY-SA 4.0.*
