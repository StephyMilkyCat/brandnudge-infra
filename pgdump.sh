#!/bin/bash

pg_dump -h localhost -p 5432 -U postgres -d postgres --schema-only -f './brandnudge-only-schema.sql';

pg_dump -h localhost -p 5432 -U postgres -d postgres --inserts -f './brandnudge-with-insert-data.sql';