drop table if exists job_roles;
create table job_roles(id int primary key, name text, department_id int);

insert
  into job_roles
values (1, 'owner', 1)
     , (2, 'manager', 2)
     , (3, 'salesman', 3)
;

-- database file is created via "sqlite3 job_roles.db < job_roles.sql" command
-- make sure file is writable by "others" group, otherwise DML operations will fail with "SQL error: attempt to write a readonly database"
-- chmod go+w job_roles.db
-- -rw-rw-rw-  1 toleg toleg 12288 гру 24 12:55 job_roles.db
