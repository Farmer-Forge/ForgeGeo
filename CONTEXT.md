# ForgeGeo

Read-only reference geography that any Forge app can load into its database. It holds places, never users or their data.

## Language

**Layer**:
One set of reference shapes of a single kind, loaded together from one published source.
_Avoid_: dataset (that's the provenance record), map, table

**State**:
One of the 56 US Census state-level areas: the 50 states, DC, Puerto Rico, the US Virgin Islands, Guam, American Samoa and the Northern Mariana Islands. Identified by its two-letter USPS code.
_Avoid_: territory (as a separate kind), province, region

**Boundary**:
The shape of one State in a Layer, as published by its source.
_Avoid_: polygon, outline, border (a border is where two Boundaries meet)

**Vintage**:
The published edition of a Layer's source, named as the source names it (for example `cb_2025_us_state_500k`).
_Avoid_: version, release (those are ForgeGeo's own tags)

**Dataset**:
The record of which Vintage of a Layer a database holds, and the checksum of the source it came from.
_Avoid_: layer, manifest
