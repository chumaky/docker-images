# Build Images

``` bash
docker build -t chumaky/datero_engine:15.2 -f datero_engine_v15.docker .
docker build -t chumaky/datero_engine:16.2 -f datero_engine_v16.docker .
docker build -t chumaky/datero_engine:16.3 -f datero_engine_v16.docker .
docker build -t chumaky/datero_engine:16.6 -f datero_engine_v16.docker .
docker build -t chumaky/datero_engine:17.2 -f datero_engine_v17.docker .
docker build -t chumaky/datero_engine:17.6 -f datero_engine_v17.docker .
docker build -t chumaky/datero_engine:18.2 -f datero_engine_v18.docker .
docker build -t chumaky/datero_engine -f datero_engine_v17.docker .
```

Datero Engine 18.2 uses `duckdb_fdw` for DuckDB and SQLite files. For SQLite,
define foreign tables explicitly and mark the primary key with `OPTIONS (key 'true')`
to enable UPDATE and DELETE. `IMPORT FOREIGN SCHEMA` is not supported for SQLite
by the included DuckDB FDW 1.4.1. The first SQLite connection may download DuckDB's
SQLite scanner extension.
