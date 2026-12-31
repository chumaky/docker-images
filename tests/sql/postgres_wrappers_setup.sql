create extension wrappers;

-- Discover the handlers provided by this extension.
select p.proname
  from pg_proc      p
  join pg_depend    d on d.classid = 'pg_proc'::regclass and d.objid = p.oid
  join pg_extension e on d.refclassid = 'pg_extension'::regclass and d.refobjid = e.oid
 where e.extname = 'wrappers' 
   and p.prorettype = 'fdw_handler'::regtype
 order by p.proname
;

-- Native FDW: read the seeded Redis hash.
create foreign data wrapper redis_wrapper
  handler redis_fdw_handler
  validator redis_fdw_validator;

create server redis_server foreign data wrapper redis_wrapper
  options (conn_url 'redis://redis:6379/0');

create foreign table roles (key text, value text)
  server redis_server
  options (src_type 'hash', src_key 'demo:roles');

select * from roles order by key;

-- Wasm FDW: download the pinned OpenAPI module on demand and query a local API.
create foreign data wrapper wasm_wrapper
  handler wasm_fdw_handler
  validator wasm_fdw_validator;

create server api_server foreign data wrapper wasm_wrapper
  options (
    fdw_package_url 'https://github.com/supabase/wrappers/releases/download/wasm_openapi_fdw_v0.2.0/openapi_fdw.wasm',
    fdw_package_name 'supabase:openapi-fdw',
    fdw_package_version '0.2.0',
    fdw_package_checksum 'f0d4d6e50f7c519a66363bd8bdbe1ea8086ca810ca14b43fb0ed18b64acdf6aa',
    base_url 'http://api'
  );

create foreign table users (id text, name text)
  server api_server
  options (endpoint '/users.json', rowid_column 'id');

select * from users order by id;

-- Join data from the native Redis FDW and the dynamically loaded Wasm FDW.
-- Materialize Redis once because Wrappers 0.6.4 can return no rows on rescans.
  with redis_roles as materialized (select * from roles)
select users.id
     , users.name
     , redis_roles.value as role
  from users 
  join redis_roles on users.id = redis_roles.key
 order by users.id
;

do $$
declare
  actual text[];
begin
    with redis_roles as materialized (select * from roles)
  select array_agg(users.name || ':' || redis_roles.value order by users.id)
    into actual
    from users 
    join redis_roles on users.id = redis_roles.key
  ;

  if actual is distinct from array['Alice:admin', 'Bob:editor', 'Carol:viewer'] then
    raise exception 'Unexpected joined data: %', actual;
  end if;
end;
$$;
