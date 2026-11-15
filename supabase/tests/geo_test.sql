-- ForgeGeo v0.1.0: the geo schema, its data and its grants.
-- Needs the boundary data loaded (supabase db reset does it through [db.seed]).
-- Run on Ralph from the repo root: supabase test db. Rolled back at the end.
begin;
select plan(34);

-- Schema
select has_table('geo', 'us_states', 'geo.us_states exists');
select has_table('geo', 'dataset', 'geo.dataset exists');
select has_index('geo', 'us_states', 'us_states_boundary_idx', 'us_states has a GiST index on boundary');

-- Data
select is((select count(*)::int from geo.us_states), 56, '56 states: 50, DC, PR, VI, GU, AS, MP');
select is((select source_sha256 from geo.dataset where layer = 'us_states'),
  '9cbfe171dad1555e11770c981d8f4db9e687a65c86f5bdae684eeb487e2e9b80', 'dataset records the source zip''s sha256');
select is((select row_count from geo.dataset where layer = 'us_states'), 56, 'dataset records 56 rows');
select is((select count(*)::int from geo.us_states where not st_isvalid(boundary)), 0, 'every boundary is valid');

-- Known points (lat, lng). Border pairs sit about 2 km either side of a line.
select is(geo.state_at(st_point(lng, lat)::geography), want, 'state_at: ' || name)
from (values
  ('Denver',          39.7392, -104.9903,  'CO'),
  ('Kings Beach',     39.2377, -120.0266,  'CA'),
  ('Incline Village', 39.2513, -119.9729,  'NV'),
  ('Four Corners NE', 37.02,   -109.02,    'CO'),
  ('Four Corners NW', 37.02,   -109.07,    'UT'),
  ('Four Corners SE', 36.98,   -109.02,    'NM'),
  ('Four Corners SW', 36.98,   -109.07,    'AZ'),
  ('Portland',        45.5152, -122.6784,  'OR'),
  ('Vancouver WA',    45.6387, -122.6615,  'WA'),
  ('Key West',        24.5551, -81.78,     'FL'),
  ('Honolulu',        21.3069, -157.8583,  'HI'),
  ('San Juan',        18.4655, -66.1057,   'PR'),
  ('St Thomas',       18.3419, -64.9307,   'VI'),
  ('Adak (Aleutians, -176.65)', 51.88, -176.65, 'AK'),
  ('Attu (Aleutians past the antimeridian, +173.2)', 52.93, 173.2, 'AK')
) as t(name, lat, lng, want);

-- state_at and distance_to_state_m must agree. On a long straight border
-- segment (Montana's 49th parallel, -113.0099..-112.3650) a point just north
-- of the line is outside Montana for state_at, so its distance can't be 0.
select ok(geo.state_at(st_point(-112.68745, 48.9989)::geography) is null,
  'a point about 20 m north of the MT/Canada line is in no state');
select ok(geo.distance_to_state_m(st_point(-112.68745, 48.9989)::geography, 'MT') > 0,
  '... and its distance to Montana is more than 0');

select ok(geo.state_at(st_point(-60, 30)::geography) is null, 'state_at: a point in the Atlantic is in no state');

-- Distance
select is(geo.distance_to_state_m(st_point(-104.9903, 39.7392)::geography, 'CO'), 0::float8, 'distance to the state a point is in is 0');
select ok(geo.distance_to_state_m(st_point(-120.0266, 39.2377)::geography, 'NV') between 1000 and 2600,
  'Kings Beach is roughly 1.8 km from Nevada');
select ok(geo.distance_to_state_m(st_point(-104.9903, 39.7392)::geography, 'ZZ') is null, 'distance to an unknown code is null');

-- Grants
select ok(not has_schema_privilege('anon', 'geo', 'usage'), 'anon has no usage on geo');
select ok(has_schema_privilege('authenticated', 'geo', 'usage'), 'authenticated has usage on geo');
select ok(not has_function_privilege('anon', 'geo.state_at(geography)', 'execute'), 'anon cannot execute state_at');
select ok(not has_table_privilege('authenticated', 'geo.us_states', 'insert'), 'authenticated cannot insert boundaries');

-- Function settings
select is((select proconfig from pg_proc where oid = 'geo.state_at(geography)'::regprocedure),
  array['search_path=extensions, public, pg_temp'], 'state_at pins its search_path');
select is((select proconfig from pg_proc where oid = 'geo.distance_to_state_m(geography, text)'::regprocedure),
  array['search_path=extensions, public, pg_temp'], 'distance_to_state_m pins its search_path');

select * from finish();
rollback;
