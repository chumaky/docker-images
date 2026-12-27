create extension postgis;
create extension ogr_fdw;

create server shapefile foreign data wrapper ogr_fdw
options (datasource '/tmp/test', format 'ESRI Shapefile', updateable 'false');

create foreign table pt_two (
    fid bigint,
    geom geometry(Point, 4326),
    name varchar(50),
    age integer,
    height double precision,
    birthdate date
) server shapefile options (layer 'pt_two');

select fid, ST_AsText(geom) as geom, name, age, height, birthdate
from pt_two order by fid;

select name, age, height from pt_two
where height < 5.7 and geom && ST_MakeEnvelope(0, 0, 1, 1, 4326);
