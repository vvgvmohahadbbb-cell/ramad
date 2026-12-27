# Phase 4 — Combat (in progress)

## Slice 1 — enemy archetypes (0.5.0)

Eight archetypes, one builder shared by the host simulation and the client ghost
(`src/enemies/zombie_types.gd`). Each entry carries the silhouette parts and the numbers.

| id | Arabic | silhouette | speed | health | damage |
| --- | --- | --- | --- | --- | --- |
| walker | زاحف | hunched, arms out | 2.3 | 60 | 12 |
| runner | عدّاء | tall, thin, arms back | 4.4 | 40 | 9 |
| brute | ضخم | very wide, head sunk | 1.6 | 220 | 26 |
| crawler | زاحف أرضي | flat to the ground | 1.9 | 45 | 14 |
| screamer | صارخ | long neck, jaw open, arms up | 2.6 | 50 | 10 |
| bloater | منتفخ | barrel belly, stubby legs | 1.2 | 300 | 30 |
| spitter | باصق | hunchback, one long arm | 2.0 | 90 | 16 |
| soldier | جندي | upright, helmet, pads | 2.8 | 140 | 18 |

Spawn mix is weighted; brute, bloater and soldier scale their weight with the kill count so they stay
rare early.

### Verification
- Headless 22/22: archetype count, every archetype has a distinct height x width, crawler lower than a
  walker, brute wider, screamer taller.
- Gameplay 14/14, live relay 4/4 (the snapshot now carries the archetype id).
- Staged screenshots: `ramad-p4-types.png` (line-up, all eight labelled), `ramad-p4-crowd.png` (mixed
  crowd walking in).

### Not done yet in Phase 4
Nine weapons, four equipment items, wave director, elite traits, damage types and resistances, hit
markers, damage numbers, kill feedback, online damage events.
