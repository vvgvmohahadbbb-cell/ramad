# RAMAD — Game Design Document

Working title: **RAMAD** (رَماد, "ash"). Name candidates and the naming decision are in §17.
Platform: Android (APK), portrait-independent, touch-first. Engine: Godot 4.8, GDScript.
Mode: 1–4 player online co-op, plus fully offline solo.

---

## 1. Vision and pillars

A first-person zombie shooter you can play alone in a dark room or with three friends on the same
evening, built to run at 30 fps on a cheap Android phone. Inspiration is SAS: Zombie Assault 4's
*loop* (classes, wave missions, loot boxes, weapon augments) — not its art, names, maps, sounds or
content. Everything visual, audible and named is original or CC0-licensed stock.

Four pillars, in priority order:

1. **It runs.** 30 fps on a PowerVR GE8320 / 3 GB RAM phone, no exceptions, no "medium settings
   only" escape hatch. Every feature is budgeted against §14 before it is built.
2. **Co-op that stays connected.** Four players in one session see the same zombies. The netcode is
   built in Phase 3, not bolted on at the end.
3. **Two things no other zombie shooter on the phone does:** enemies that adapt to how you fight
   (§8), and a blackout with a dying flashlight that some enemies fear (§9).
4. **Respect the player's time.** No real-money purchases. Missions are 8–15 minutes. Grinding is
   capped: a crate is earned every 2–3 missions, not every 20.

### Lessons taken from the reference game's players (not its content)

Reviews of SAS4 praise co-op with friends, class and weapon variety, and short casual sessions;
they complain about repetitive grinding, desync and disconnects, monetisation prompts, and few maps
with rare updates (sources in CREDITS.md §Research). Each complaint maps to a design rule here:

| Complaint | Our rule |
| --- | --- |
| Repetitive grinding | 4 mission types rotated per map, difficulty tiers, crate every 2–3 missions, XP curve tuned so the first 10 levels take ~2 hours |
| Desync / disconnects | Host-authoritative sim with client-side interpolation, reconnect window, version gate, host-loss handled explicitly (§11) |
| Monetisation | None. No real money, no ads, no timers |
| Few maps | 3 maps shipped in 1.0, each supporting all 4 mission types, with a map-vote in the lobby |

Mobile-FPS control research (same source file) is consistent: keep the left thumb on movement only,
put fire/reload under the right thumb's resting arc, and use *assisted* aiming (snap-toward, not
auto-kill). That is the scheme in §12.

---

## 2. Core loop

**Session loop (8–15 min):** Lobby (choose class, weapons, map, mission) → drop in → 3–10 waves of
zombies with the mission's objective running underneath → boss or extraction → results screen (XP,
credits, crate) → back to lobby.

**Meta loop:** earn XP and credits → level the class → open crates for weapons/armour → install mods
→ take on a higher difficulty tier of the same map.

**Moment loop (5–20 s):** aim-assisted shot → hit marker and damage number → zombie staggers →
reload or switch weapon → reposition before the pack closes in.

Failure is cheap: dying puts you in a downed state for 30 s (teammates can revive), then respawn at
the next wave boundary. A wipe ends the mission with partial rewards, never zero.

---

## 3. Classes

Three classes, each with a base stat line, one signature ability on a cooldown, and a 3-branch
skill tree (Phase 6). Class choice is per mission, not permanent.

| | Assault (مهاجم) | Medic (طبيب) | Heavy (حامل رشاش ثقيل) |
| --- | --- | --- | --- |
| Base HP | 2000 | 1800 | 2200 |
| Move speed | 100% | 105% | 88% |
| Ability | **Adrenaline**: +40% fire rate, +30% reload speed, +15% move for 6 s (30 s cd) | **Field Kit**: drop a medkit (heals 40% over 8 s, 3 charges, shared with the team) + revive 2× faster | **Hold the Line**: +35% damage, +2 pierce, −25% move for 8 s (35 s cd) |
| Passive | +10% reload speed | +25% self-heal from all sources | −20% weapon spread on LMG class |

Skill branches (Phase 6, 6 nodes each, 1 point per level from level 3):
Assault: *Rate of Fire* / *Mobility* / *Grenades*. Medic: *Healing* / *Team Aura* / *Survival*.
Heavy: *Sustained Fire* / *Armour* / *Deployables*.

---

## 4. Weapons

Nine weapons. The player always carries a **sidearm (infinite reserve ammo)** plus **two** of the
other eight. Damage types: physical, fire, acid, electric (§6 resistances).

| # | Weapon | Class | Role | Notes |
| --- | --- | --- | --- | --- |
| 1 | Sidearm pistol | pistol | never-dry backup | infinite reserve, 12-round mag |
| 2 | SMG | light | close-range DPS | high RoF, wide spread |
| 3 | Assault rifle | mid | all-rounder | 30-round mag, moderate recoil |
| 4 | Shotgun | light | burst at 5 m | 8 pellets, heavy falloff |
| 5 | Sniper rifle | heavy | single-target, pierce 2 | slow bolt, scope zoom |
| 6 | LMG | heavy | sustained suppression | 100-round belt, move penalty |
| 7 | Flamethrower | heavy | area denial, fire DoT | short cone, ammo-hungry |
| 8 | Rocket launcher | heavy | crowd clear | splash 4 m, slow reload |
| 9 | Arc rifle (electric) | mid | chain + brief stun | chains to 3 targets within 6 m |

Weapon stats are data-driven (`data/weapons/*.tres`), never hard-coded in scripts, so balance passes
do not touch code.

**Mods (augments)** roll per weapon with rarity: +damage %, +fire rate, +mag size, +reload speed,
+crit chance, +pierce, elemental conversion, ammo-on-kill. Rarity sets mod slots:
Common 1, Uncommon 1, Rare 2, Epic 3, Legendary 4.

---

## 5. Equipment

Four consumable slots, refilled at mission start (no in-mission purchase):
- **Frag grenade** — 3 carried, physical AoE.
- **Auto turret** — deployable, 45 s lifetime, fires at nearest zombie, 200 rounds.
- **Medkit** — self or teammate, heals 50% over 5 s.
- **High-damage ammo crate** — +40% damage for 20 s for whoever picks it up.

**Armour** is a single equipped piece with four resistances (physical / fire / acid / electric) and
one or two mod slots. Armour sets are found in crates; the trade-off is always resist-vs-mobility:
heavy plates resist more and slow you down.

---

## 6. Enemies

Eight base types, all original designs, low-poly with clear silhouettes so they read at 30 fps on a
small screen.

| Type | Behaviour | Counter |
| --- | --- | --- |
| Walker | slow melee, comes in packs | anything |
| Runner | sprints, low HP, flanks | shotgun, turret |
| Brute | huge HP, knockback slam | sniper, rockets, armour-piercing |
| Spitter | ranged acid projectile, leaves a pool | close the distance, electric stun |
| Bomber | charges and detonates on contact | kill at range |
| Screamer | does not attack; buffs and calls more | priority target |
| Crawler | low, fast, hard to hit, climbs | flamethrower, grenades |
| Armoured | 60% physical resist | fire, electric |

**Elites:** any base type can spawn as an elite with 1–3 random traits — *Swift*, *Regenerating*,
*Shielded* (frontal shield, flank it), *Volatile* (explodes on death), *Armoured+*, *Light-fearing*
(flees the flashlight). Elites are visually marked (glow, size, name tag) and drop better loot.

**Bosses** (one per map, Phase 5): Docks — *The Brood* (spawns crawlers, ground slam); Hospital —
*The Surgeon* (teleports, acid clouds, summons spitters); Power Station — *The Dynamo* (electric
aura, forces blackouts, charges). Each boss has 2 phases and a telegraphed attack the player can
learn.

**Damage types and resistances.** Every enemy has a resist vector; every weapon deals one type.
Armoured enemies teach "switch weapons", and the adaptive system (§8) makes switching mandatory.

---

## 7. Missions and maps

Three maps at 1.0, each supporting all four mission types, each with its own boss:

1. **الميناء — The Docks** (open, containers, cranes; tight alleys) — tutorial-friendly.
2. **المستشفى — The Hospital** (corridors, wards, morgue; vertical) — tight spaces, spitters.
3. **محطة الطاقة — The Power Station** (industrial yard, turbines, catwalks) — blackouts are worst here.

Four mission types:
- **Survival (الصمود):** 3–10 waves, boss on the last wave.
- **Power Keys (مفاتيح الكهرباء):** repair 3 generators (12 s hold each) while waves attack; lights
  come back on progressively, which changes the blackout mechanic mid-mission.
- **Defence (الدفاع عن نقطة):** protect a core for 6 minutes; the core has HP and can be repaired.
- **Boss Hunt (مطاردة الزعيم):** find the boss through roaming elites, kill it, extract.

Difficulty tiers: Normal / Hard / Nightmare, scaling HP, spawn rate and elite count, with rewards to
match. Tier is chosen in the lobby; the tier is part of the saved mission record.

---

## 8. Signature mechanic 1 — Adaptive enemies

The game watches what you shoot with.

- A rolling 60-second window tracks the damage share of each damage type across the whole squad.
- When one type exceeds **45%** of all damage dealt, the next wave spawns **adapted** variants with
  **50% resistance** to that type, marked by a coloured glow in that element's colour.
- The HUD tells the player plainly: «الوحوش تكيّفت مع النار» with the type named. The mechanic is
  never hidden: it is a puzzle, not a punishment.
- Adaptation decays: if the share drops under 30%, adapted spawns stop on the following wave.
- In solo, adaptation uses the single player's damage share. Online, it is squad-wide, which makes
  the mechanic a coordination problem between friends.

Success test (Phase 7): a scripted test drives damage shares and asserts adapted spawns appear,
carry the right resistance, and disappear after diversification.

---

## 9. Signature mechanic 2 — Blackout and the flashlight

- Map power is a state machine: *powered → flicker → blackout → restored*. Blackouts are scripted at
  set waves and can also be triggered by bosses and by destroyed generators.
- In blackout: ambient light drops to near zero, fog thickens, and the flashlight is the main source
  of light. The flashlight has a **battery** (180 s of continuous use) with pickups scattered on the
  map; the HUD shows battery, and the beam visibly dims below 25%.
- **Light-fearing enemies** (crawlers, and *Shade* elites) slow down and take **+25% damage** while
  inside the beam, and retreat from it. Armoured and brute types ignore light.
- Zombies spawning during a blackout get a small speed bonus, so a blackout is a real threat, not
  just a filter.
- Players can carry a flare (one per mission) that lights an area for 60 s — the co-op answer to
  blackout.

Success test (Phase 7): a scripted test toggles blackout, asserts light-fearing enemies retreat and
take bonus damage, asserts battery drains and recharges from pickups, and asserts the HUD state.

---

## 10. Progression

- **XP and levels:** levels 1–50 per class (shared account level plus per-class levels). First 10
  levels in ~2 hours of play.
- **Credits:** earned per mission, spent on crate keys? No — credits buy specific mods from a rotating
  shop (deterministic, so grinding has a guaranteed payoff) and crates are earned, never bought.
- **Crates:** Standard / Rare / Elite, with rarity weights (Common 55 / Uncommon 27 / Rare 12 /
  Epic 5 / Legendary 1). Earned: one Standard per 2–3 missions, Elite from boss kills at Nightmare.
- **Mods:** installed on weapons and armour; removable, not destroyed (no punishing RNG).
- **Save:** local JSON under `user://save.json`, schema-versioned with a migration function, so a
  game update never wipes progress (Phase 6 success criterion). Cloud save is out of scope for 1.0.
- **No real-money purchase of any kind.**

---

## 11. Online model

- **Topology:** host-authoritative. One player's device runs the zombie simulation and owns the
  world state; the server relays. Clients send input and their own player state, receive snapshots,
  and interpolate.
- **Transport:** one Cloudflare Worker + one Durable Object per room (SQLite backend, WebSocket
  Hibernation API), room code = 6 characters, quick play joins the open room with space.
- **Protocol:** binary-ish compact JSON per message (field-name-free arrays), host snapshot at 10 Hz,
  client input at 8 Hz, heartbeat 1 s. Version handshake in the join message; a mismatched client
  gets a clear «حدّث اللعبة» message with the download link.
- **Reconnect:** 30 s window, state restored from the host's snapshot.
- **Host leaves:** the room announces it, the remaining players get a "continue solo / new room"
  prompt, and the session ends cleanly rather than hanging. Promotion of a new host is out of scope
  for 1.0 (recorded in DECISIONS.md).
- **Free-plan budget:** see DECISIONS.md D-07. No D1 database. No per-tick storage writes. Room
  object hibernates when empty; a daily guard refuses new rooms before the account's shared quota
  can be hurt.

---

## 12. Controls and UI

- Left half: virtual joystick (fixed or dynamic, size adjustable).
- Right half: drag to look; sensitivity slider; optional gyro later.
- Right thumb arc: fire (large), reload, weapon switch, ability, flashlight, grenade, turret.
- Left thumb arc: sprint, crouch (toggle), jump.
- **Aim assist:** three levels (off / snap / snap+slow) that pull the crosshair toward a target
  inside a cone — never auto-fire, never auto-kill.
- **Optional auto-fire:** fires while the crosshair is on an enemy; off by default.
- Fully movable, resizable buttons with a saved layout; a reset button.
- HUD: health, armour, ammo, minimap (north-up, enemies as dots during blackout only when lit),
  teammate names and health, wave counter, objective marker, mission timer.
- Settings: language (AR/EN with full RTL layout), gore toggle (hides blood and gibs), reduce
  flashing, FOV, render scale, FPS counter, and a **copy error log** button that puts the last
  errors on the clipboard so the owner can paste them from his phone.

---

## 13. Art and audio direction

- Low-poly, flat-shaded, readable silhouettes; 512 px texture atlas; vertex colours where possible.
- Palette: cold desaturated greys and greens, warm sodium-lamp orange for safe areas, hard red for
  danger. Darkness is real darkness, not a filter.
- Sources: Quaternius (Zombie Apocalypse Kit, 50+ Low-Poly Guns), Kenney (weapon and audio packs),
  OpenGameArt CC0 sounds. Every file used is listed in CREDITS.md with its licence and URL.
- Audio: no music in-mission except a low drone during blackouts; stingers for wave start, boss, and
  a teammate down. Gun sounds must be distinguishable at 30 fps by ear alone.

---

## 14. Performance budget (the phone is the spec)

Target device: 720×1600, PowerVR Rogue GE8320, 3 GB RAM, no computer available for testing.

| Budget | Value |
| --- | --- |
| Frame rate | 30 fps floor, 60 target on better phones |
| Renderer | Compatibility (GLES3), render scale 0.75 default (setting 0.6–1.0) |
| Lights | 1 directional (moonlight) + flashlight spot + max 1 transient light |
| Shadows | off by default; blob shadow quads under characters |
| Draw calls | < 120 visible |
| Zombies | pooled, max 24 alive on screen, max 40 in the sim, distance cull 45 m |
| Physics | raycast bullets, CharacterBody3D only, no rigid bodies for debris |
| Textures | 512 px max, one atlas per map |
| Memory | < 400 MB RSS |

Every phase report includes measured numbers where measurement is possible, and states plainly what
could not be measured without the real device.

---

## 15. Localisation

Arabic (RTL, default) and English, all strings in `data/i18n/*.csv` (Godot translation CSV), no
hard-coded UI text. RTL is a layout mode, not a text flip: the HUD mirrors, the joystick stays on
the left (movement is a motor habit, not a reading direction), and the minimap stays top-right.

---

## 16. Risks and open questions

| Risk | Mitigation |
| --- | --- |
| Godot 4.8 + Android export in CI is fiddly (SDK/NDK/JDK 17) | Phase 1 is dedicated to proving the pipeline before any gameplay exists |
| Low-end GPU cannot hold 30 fps with 24 zombies | Budgets above, LOD, animation throttling, and a hard cap that adapts to measured fps |
| Cloudflare free quota shared with the owner's Discord bot | Hibernation-only design, no D1, daily guard, concurrency cap (DECISIONS D-07) |
| Owner stops the project mid-way | Repo is the memory: PROGRESS.md, resumable at any phase |
| Keystore lost = updates impossible | Keystore + password backed up in the owner's vault and delivered to him (Phase 1) |

Open questions for the owner (not blocking Phase 0/1): final name; whether friends need the APK link
public; portrait vs landscape preference for gameplay (default: landscape for FPS, portrait menus).

---

## 17. Naming

Three original candidates, all short, pronounceable in Arabic and English, none a translation of the
reference game's name:

1. **RAMAD — رَماد** ("ash"). Ties to a city burned down and to the grey palette; one word, no
   religious connotation, easy to type. **Recommended.**
2. **SIRAJ — سِراج** ("lamp"). Names the flashlight/blackout mechanic directly; warm and memorable,
   but reads slightly devotional in Arabic, which may not suit a zombie shooter.
3. **HISN — حِصن** ("bastion"). Names the defence missions and the co-op "hold out" fantasy; strong
   and martial, but generic in the shooter market.

Working title until the owner picks: **RAMAD**. The repo, package id and save path use `ramad`, and
renaming later touches only `project.godot`, the package id and the store/README strings (recorded in
DECISIONS D-01).
