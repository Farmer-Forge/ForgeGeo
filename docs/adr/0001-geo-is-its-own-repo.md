# geo is its own repo, not part of ForgeDB

Campsites needed state boundaries before it uses ForgeDB, and a ForgeDB release is applied whole, so shipping `geo` inside ForgeDB would have made Campsites adopt all of ForgeDB (and wait on the shared-project decisions) to get a lookup table. `geo` has no dependency on `forge` (no auth, no households), so it ships on its own tags with the same copy-from-tag adoption (Shawn, 2026-11-15).
