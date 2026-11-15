# Boundaries ship as a data file, not a migration

The schema is a migration; the Boundaries are a separate, idempotent SQL data file loaded with `psql` (or an app's local seed). At 1:500k the file is about 6 MB, which is heavy for migration history, and a new Vintage is a data change that every adopting database must be able to reload without a schema change. The cost: a new database needs one extra load step, and the Dataset row is how you check it was done.
