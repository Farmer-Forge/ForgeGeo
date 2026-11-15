# ForgeGeo

Read-only US reference geography that any Forge app can load into its Supabase database. It holds places, never users or their data. Terms are defined in [CONTEXT.md](CONTEXT.md); decisions are in [docs/adr/](docs/adr/).

**v0.1.0** has one Layer: the US States.

## What's in the schema

Everything lives in the `geo` schema (migration `supabase/migrations/20261115000000_create_geo.sql`):

| Object | What it is |
|---|---|
| `geo.us_states(code, name, fips, boundary)` | The 56 Census state-level areas (50 states, DC, PR, VI, GU, AS, MP). `code` is the USPS code; `boundary` is `geometry(MultiPolygon, 4326)` with a GiST index. |
| `geo.dataset(layer, source_url, vintage, source_sha256, row_count, loaded_at)` | Which Vintage of each Layer this database holds, and the sha256 of the source zip it was built from. |
| `geo.state_at(p geography) → text` | The code of the State whose Boundary covers `p`, or null (offshore, outside the US). On a shared border, the lowest code wins. |
| `geo.distance_to_state_m(p geography, state_code text) → double precision` | Metres from `p` to that State, 0 when inside, null for an unknown code. |

**Grants:** nothing for `anon`. `authenticated` and `service_role` get `usage`, `select` and `execute`; nobody but the owner can write. RLS is on with a read-only policy. `geo` is **not** meant to be in `[api] schemas`: apps reach it through their own functions.

**PostGIS** may live in `public` (older projects) or `extensions` (new Supabase projects). The migration leaves an existing install where it is, and the functions' `search_path` (`extensions, public, pg_temp`) covers both.

## The data

| | |
|---|---|
| Source | US Census Bureau, Cartographic Boundary Files, States, 1:500,000 (public domain) |
| Vintage | `cb_2025_us_state_500k` |
| Source URL | https://www2.census.gov/geo/tiger/GENZ2025/shp/cb_2025_us_state_500k.zip |
| Source zip sha256 | `9cbfe171dad1555e11770c981d8f4db9e687a65c86f5bdae684eeb487e2e9b80` |
| Data file | `supabase/data/us_states_cb_2025_500k.sql` (6.2 MB) |
| Data file sha256 | `e2b41736fef54c817bdd5876d4c8e1e5ea17528e4be735d181d6625ff888ecae` |

The data file is an idempotent upsert keyed on `code`, plus the `geo.dataset` row. Loading it again changes nothing but `loaded_at`. It ships as a data file rather than a migration ([ADR 0002](docs/adr/0002-boundaries-ship-as-data-not-migrations.md)).

**Rebuilding it** (only for a new Vintage): `python3 -I scripts/build-us-states.py > supabase/data/us_states_<vintage>.sql`. It needs only the Python standard library. It checks the zip's sha256 and the record count, and its output is deterministic. A new Vintage means updating the constants at the top of the script, a new data file, a reload in each database, and each app recomputing whatever it derived from the Boundaries.

## Adopting it in an app

1. Copy `supabase/migrations/20261115000000_create_geo.sql` and `supabase/data/us_states_cb_2025_500k.sql` from a tag, byte for byte. Don't edit either one. You may rename the migration to fit your app's numbering, as long as its contents are unchanged.
2. Record the tag and both sha256s in your app's schema docs.
3. Load the data once per database: `scripts/load-us-states.sh --db-url <url>` (it needs `psql`), or add the data file to your local `[db.seed] sql_paths` so `supabase db reset` loads it. Some single statements in the file are large (Alaska's is about 2.4 MB). A Supabase CLI build that caps statements at its default 256 KB scanner buffer fails the seed with `bufio.Scanner: token too long`. If so, set `SUPABASE_SCANNER_BUFFER_SIZE=5MB` (CLI 2.117 seeds it fine as is). `psql` has no such limit. Pass the password through `~/.pgpass` or `PGPASSWORD`, not in the URL, so it doesn't show in `ps`.
4. Don't add `geo` to the Data API's exposed schemas.
5. Check the load: `select layer, vintage, row_count from geo.dataset` should show `us_states | cb_2025_us_state_500k | 56`.

## Testing (on any machine with Docker; for Farmer-Forge, that's Ralph)

```bash
supabase start      # local ports 54360–54369
supabase test db    # pgTAP: supabase/tests/geo_test.sql (34 tests)
supabase stop --no-backup
```

The tests need the data loaded, which `start` and `db reset` do through `[db.seed]`.
