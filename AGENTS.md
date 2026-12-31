# Repository context

This repository builds PostgreSQL Docker images with foreign data wrapper (FDW) extensions for the `chumaky` Docker Hub namespace. FDWs expose external databases, files and other data sources as PostgreSQL foreign tables, allowing SQL queries and joins across different sources. The individual images also serve as building blocks for the combined Datero Engine image used by the Datero data virtualization platform.

## Repository layout

- `v15/` through `v19/`: individual FDW Dockerfiles, grouped by PostgreSQL major version. Files are named `postgres_<source>.docker`.
- `datero/`: combined engine Dockerfiles named `datero_engine_v<major>.docker`. They copy extension artifacts and runtime libraries from compatible individual FDW images into an official PostgreSQL base image.
- `tests/`: individual FDW Compose demos, SQL initialization scripts, and test fixtures.
- `datero/tests/`: integration demo that exercises the combined engine against several data sources.
- `demo/`: older examples for reference.
- `stat/`: Docker Hub image statistics collection, separate from the image build and test workflow.
- `for_future/`: older experimental build automation. The root `build.sh` is the current individual-image build entry point.

The root `README.md` is the public catalog of supported FDWs, image tags, tests, Datero compatibility, and measured image sizes. Use the actual Dockerfiles and Compose definitions to verify current versions and dependencies.

## Building images

- Base images on the official `docker.io/postgres:<base_tag>` image. Keep the PostgreSQL major version and server development package compatible with the selected base tag. For new versions, check upstream FDW support and package availability before building.
- Follow the multi-stage approach used in modern Dockerfiles (introduced with PostgreSQL 16.4). Download pinned upstream FDW sources, install build dependencies, and compile with PostgreSQL's PGXS where supported in the build stage. Copy extension SQL/control files, shared libraries, and required utilities into a clean final stage. Install or copy the necessary runtime libraries and clean apt package lists. Keep compilers, headers and source archives out of the final image.
- Prefer an upstream release tag. If PostgreSQL compatibility requires an unreleased change or fork, pin its commit and explain the choice in the Dockerfile and README. Check shared-library ABI compatibility and dependent libraries when updating a base version. Some existing Dockerfiles use architecture-specific library paths; verify the target platform before changing these.
- Preserve the official PostgreSQL entrypoint and normal database initialization behavior. Extensions are available to be enabled per database with `CREATE EXTENSION`.
- Individual images are named `chumaky/postgres_<source>_fdw`, with versioned tags of the form `<postgres_version>_fdw<fdw_version>`. Some variants include an additional dependency version in the tag. `latest` is a convenience tag for the selected release.
- Keep OGR and PostGIS together in `postgres_ogr_postgis_fdw`. Its Dockerfile builds directly from PostgreSQL, compiles `ogr_fdw` from source, and installs the GDAL runtime and PostGIS. The versioned tag appends `_postgis<postgis_version>`. Its demo uses native PostGIS geometry.
- The `postgres_wrappers_fdw` image extracts the pinned, checksum-verified Supabase release package built with `all_fdws` into the official PostgreSQL base. Wrappers 0.6.4 supports PostgreSQL up to 18. Its Compose demo queries a native Redis FDW and dynamically loads the OpenAPI Wasm FDW to query a local HTTP fixture, then joins and checks the results.

Build an individual image from the repository root using `./build.sh <source> <tag> <base-directory>`. For example:

```bash
./build.sh mysql 19.0_fdw2.10.0 v19
```

The script defaults to `latest` and `v19` at the time of writing, uses `--no-cache`, and redirects the build output to `build.log`. For interactive diagnostics, run the equivalent Docker build directly:

```bash
docker build --progress=plain -t chumaky/postgres_mysql_fdw:19.0_fdw2.10.0 -f v19/postgres_mysql.docker v19
```

Combined engine images have tags matching PostgreSQL versions. When updating an engine, ensure all contributing images use the same compatible PostgreSQL base, and update the engine's FDW list, runtime dependencies, and README compatibility matrix as applicable. See `datero/README.md` for build commands. Individual FDW changes do not automatically imply a Datero Engine upgrade.

## Testing images

Use the matching Compose demo in `tests/postgres_<source>_compose.yml`. The demos usually start PostgreSQL and a target data source on the same Compose network, with initialization SQL mounted into `/docker-entrypoint-initdb.d/`. File-based FDWs mount their fixture files into PostgreSQL. SQL creates the extension, foreign server, user mapping where required, foreign tables or imported schema, and demonstrates queries and supported writes.

```bash
# From the repository root
docker compose -f tests/postgres_mysql_compose.yml up -d
docker compose -f tests/postgres_mysql_compose.yml logs postgres
docker exec -it postgres psql -U postgres
docker compose -f tests/postgres_mysql_compose.yml down
```

The `tests/run.sh <source> [up|down|...]` helper is intended to run from `tests/`; its `down` action also removes volumes. SQLite has a dedicated `tests/postgres_sqlite_compose.sh` script. The combined engine tests use `datero/tests/docker-compose.yml` and `datero/tests/run.sh` from that directory.

When validating a new or changed image:

- Build the actual Dockerfile and test the locally built tag. Many existing Compose files use `latest`, so ensure the selected image is the intended version before running the demo.
- Start PostgreSQL and wait for initialization to finish. Check `pg_available_extensions`, execute `CREATE EXTENSION`, verify the installed version, and check shared-library dependencies where relevant. Run a real foreign-table query against a local fixture or data source; exercise supported inserts, updates, deletes, schema import, or other relevant capabilities.
- Check the initialization logs and run explicit queries with `psql -v ON_ERROR_STOP=1` to catch SQL failures. A running container or successful build alone does not establish that the FDW works. Database init scripts run only on a fresh PostgreSQL data directory.
- Many demos use fixed container names and host ports, especially `postgres` on port 5432. For ad hoc tests, use isolated container names or a scoped Compose project and avoid conflicting with existing services. Clean up the containers and volumes created for the test.
- Keep test fixtures small and reproducible. Include the relevant source/license when copying upstream fixtures. For OGR + PostGIS, use the `pt_two` shapefile in `tests/ogr/` and keep its companion files together. The expected records are Peter and Paul, with SRID 4326, and the spatial-filter example returns Peter.

## Documentation and image sizes

When adding or updating an FDW image, keep the root README consistent with the actual implementation:

- Individual FDW catalog entry with upstream repository, Docker Hub image link, Dockerfile, and demo.
- Available tags, including dependency versions where applicable. Distinguish locally built images from published tags when necessary.
- Image sizing table with the actual decompressed size of the image, additional size versus the matching official PostgreSQL base, and percentage growth. Use `docker image inspect <image> --format '{{.Size}}'` for byte counts; report decimal MB (`bytes / 1000000`) and calculate growth from the measured base size. Avoid comparing compressed registry download sizes with local image sizes.
- If a Datero image changes, also update its documented tag, compatibility matrix, and included FDWs.

Keep changes scoped to the requested image or PostgreSQL version. Preserve historical versions and unrelated user changes. Build and validate locally before publishing images or claiming Docker Hub tags are available. Push images only when requested.
