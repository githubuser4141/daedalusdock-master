# SS13 Ballistics & Armor Design Guidelines

> Single source of truth for the ballistics/armor overhaul. Sections 0–8 are the design spec as given;
> the `## Implementation Tracker` at the bottom is the living record of audit findings, decisions, and progress.

## 0. AI Development Workflow & Living Specification Rules

1. **Create the Master Spec File First:** Before writing or editing any game code, save this entire design document to a dedicated Markdown file in the repository (e.g., `docs/BALLISTICS_SPEC.md`). Treat this file as the single source of truth for the entire overhaul.
2. **Audit Before Coding:** Inspect the existing codebase first—specifically the stock Daedalus armor handling (to be unplugged) and the existing internal body-penetration system (to be audited and integrated, not blindly replaced). Document your findings, affected files, and a phased implementation plan in a `## Implementation Tracker` section at the bottom of `BALLISTICS_SPEC.md`.
3. **Maintain as a Living Document:**
   - Check off completed phases and record key architectural decisions, tuned constants, and resolved edge cases in `BALLISTICS_SPEC.md` as you work.
   - Never silently deviate from the spec. If a codebase constraint forces a tradeoff, flag it explicitly, explain the options, and update the spec once approved.
4. **Verify Against the Spec at Every Step:** After each major change, re-read the relevant sections of `BALLISTICS_SPEC.md` and explicitly verify your code against:
   - Conservation of energy across the full pipeline (environment → armor → backer/underlayer → biological structures).
   - The Round-vs-Armor and Material/Thickness outcome tables (checking both 50-shot averages *and* single-shot variance).
   - Location-first coverage checks (`Stops Vital Hits On` only applying when armor actually stops the round).
   - Biological tissue profiles and SPECIAL modifiers (including low-STR overpenetration vs. high-STR energy interception).
5. **No Silent Hardcoding to Pass Checks:** If test results do not match the guideline tables, tune the underlying physics variables (velocity, mass, material quality, thickness, integrity) rather than adding hardcoded per-gun or per-armor overrides.

## 1. Core Architecture & Design Intent
- **Replace Stock Handling:** Unplug the stock Daedalus armor handling & the current Daedalus - Mojave armor/ballistic handling entirely.
- **Emergent Simulation, Not Hardcoding:** This document defines **desired average outcomes**, not hardcoded lookup tables. The code should naturally produce these results through projectile variables (speed, weight, width, composition, construction, and current deformation/stability state) interacting with armor and anatomy.
- **Conservation of Energy:** Total energy transferred across armor, barriers, and mobs must never exceed the round's initial energy. (Note: Composite plates losing more structural integrity/HP per unit of energy absorbed is a material brittleness stat and does not violate conservation of energy.)
- **Holistic Penetration Pipeline:** Do not treat body armor penetration as an isolated, disconnected check. Environmental barriers (walls, cover, objects), worn armor layers (outer plate, backer, underlayer), and internal biological structures (skin, muscle, bone, organs) must all be processed as sequential barriers within one continuous penetration pipeline. A round must carry its remaining kinetic energy, velocity, and structural deformation/stability state directly from one layer into the next—so a round that deforms or destabilizes while breaching body armor enters the body in that exact compromised state rather than resetting.
- **Audit Existing Body Penetration (Do Not Blindly Replace):** Unlike the stock Daedalus armor handling (which must be unplugged entirely), do **not** automatically discard or rewrite the codebase's existing internal body-penetration system from scratch. Thoroughly audit the existing body-penetration logic first: preserve functional architecture where possible, and refactor or bridge only what is necessary to ensure it obeys this specification's unified energy budget, projectile state carry-over, biological barrier model, and SPECIAL modifiers.

---

## 2. Armor Quality, Thickness & Power Armor Rules
- **Material Quality (0–40):** Measures material effectiveness.
  - **0–5:** Flimsy materials (basic cloth, standard leather).
  - **6–10:** Soft armor (Kevlar, high-quality reinforced leather).
  - **11–15:** Kevlar reinforced with thin metal, or thin/low-grade metal.
  - **16–20:** Lightweight composite or higher-grade metal.
  - **21–30:** Reinforced metal or moderate composite.
  - **31–40:** Heavily reinforced metal or high-grade composite.
- **Thickness (Puncture / Armor Rating):** Penetration checks both Material Quality and Thickness. Overthickness (e.g., an excessively thick leather vest) can defeat rounds that normal thickness would not.
- **Extreme Thickness:** Not designed to be practical; carries severe in-game penalties. In-world thickness scales to match the target outcome rather than a fixed millimeter jump.
- **Power Armor:** Defined as high-quality, extremely thick armor. Generally does **not** pass blunt force to the wearer—a round either penetrates or does not, with leftover energy damaging the Power Armor itself. Exception: vehicle-grade rounds (autocannon and above) that fail to penetrate still transfer **Lethal** blunt damage.

---

## 3. Standardized Damage & Blunt Trauma Scale
- **None:** 0
- **Negligible:** 1–5
- **Low:** 6–12
- **Moderate:** 14–22
- **High:** 24–36
- **Severe:** 38–52
- **Lethal:** 72–110+

---

## 4. General Round-vs-Armor & Unarmored Outcomes
*(Values represent blunt trauma on stopped hits unless penetration is stated. Power Armor grounds non-penetrating blunt trauma to **None**, except Autocannon+ which deals **Lethal** blunt.)*

| Round Class | 0–5 | 6–10 | 11–15 | 16–20 | 21–30 | 31–40 | Unarmored Outcome |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Standard Pistol** (.22 LR, 9mm, .45 ACP) | Clean pen | Struggles or fails (thickness/round dependent) | Fails | Fails | Fails | Fails | Stops inside or overpenetrates with **Low-to-Moderate** (8–16) energy left; moderately altered by bone. |
| **Magnum Pistol** (.44 Mag) | Clean pen | Pens or heavy blunt | Pens or heavy blunt | Struggles; **Moderate** blunt | Fails; **Low** blunt | Fails | Dumps **Severe** energy; reliably overpenetrates (especially upper-end). |
| **Light/Fast Rifle** (5.56) | Clean pen | Clean pen | Clean pen | Rarely pens (very fast/hard only); slightly less blunt than mid/upper Magnum Pistol (**Low-to-Moderate**) | Fails; **Low** blunt | Fails | Lower overpenetration chance; depends on round durability and struck structures. |
| **Standard/Heavy Rifle** (.308, .45-70) | Clean pen | Clean pen | Clean pen | Pens if fast/hard; otherwise **Moderate-to-High** blunt | Fails; **Moderate** blunt | Fails | Dumps **High-to-Severe** energy; high overpenetration chance (more durable rounds deform less and dump slightly less). |
| **Magnum Rifle** | Clean pen | Clean pen | Clean pen | Conditional pen (velocity/integrity/thickness); if stopped: **Severe** blunt | Pen chance (pen-focused); otherwise **Moderate-to-High** blunt | Fails; **Low** blunt (upper thickness blocks most) | Dumps **Severe** energy; overpenetrates structures with minimal-to-moderate deformation. |
| **Anti-Materiel** (.50 BMG) | Clean pen | Clean pen | Clean pen | Clean pen | Clean pen | **31–35:** Pens with **Severe** energy retained.<br>**36–40 (thick):** Fails; **High** blunt. | Dumps **Severe** energy; easily overpenetrates into a second target with little-to-no disruption. |
| **Autocannon+** | Clean pen | Clean pen | Clean pen | Clean pen | Clean pen | Clean pen (if stopped by Extreme/PA: **Lethal** blunt) | Dumps **Lethal** energy; passes through multiple targets with little-to-no disruption. |

---

## 5. Material & Thickness Guidelines
*(Inheritance Rule: Any round weaker than the highest stopped class is also stopped with equal or lower blunt trauma; any round stronger than the lowest cleanly-penetrating class also penetrates with equal or lower disruption.)*

### Leather
| Thickness | Outcome |
| :--- | :--- |
| **Low (~6.5mm)** | All rounds penetrate (minimal disruption). |
| **Medium (~12mm)** | Pistol and standard rifle penetrate (low-to-moderate disruption). Magnum rifle+ penetrate cleanly. |
| **High (~18mm)** | Pistol and standard rifle penetrate (low-to-moderate disruption). Magnum rifle+ penetrate cleanly. |
| **Very High (~26mm)** | Stops .22 LR. Junk 9mm and .45 ACP may stop (**Low-to-Moderate** blunt). Better rounds penetrate; light/fast rifle suffers moderate disruption. |
| **Extreme (~80mm)** | Stops pistol rounds (**Negligible-to-Low** blunt). Low-mass, high-speed rifle rounds that fragment early may stop (**Low** blunt). Other rifle+ rounds penetrate. |

### Metal (Non-Ballistic / Mild Steel)
| Thickness | Outcome |
| :--- | :--- |
| **Low** | .22 LR struggles. Junk 9mm and .45 ACP penetrate (moderate disruption). Everything else penetrates cleanly. |
| **Medium** | Stops standard pistol. Magnum pistol penetrates (low-to-moderate disruption). All rifles penetrate. |
| **High** *(Questionable practicality)* | Stops pistol, magnum pistol (**Low-to-Moderate** blunt), non-AP rifle (**Low-to-Moderate** blunt; moderate armor damage), and usually non-AP magnum rifle (**Moderate** blunt; heavy armor damage). AP magnum rifle and anti-materiel+ penetrate. |
| **Very High** *(Impractical)* | Can stop AP rifle and AP magnum rifle. Extreme/Premium AP rifle penetrates. Anti-materiel penetrates (low-to-moderate disruption). |
| **Extreme** *(Impractical)* | Stops Extreme/Premium AP rifle, AP magnum rifle, usually Extreme AP magnum rifle, and non-AP .50 BMG. AP .50 BMG penetrates. **Negligible** blunt from magnum rifles; **None** from below. |

### Ballistic Metal (Hardened Steel)
| Thickness | Outcome |
| :--- | :--- |
| **Low** | Stops standard pistol; sometimes stops magnum pistol (**Moderate** blunt). Rifles penetrate. |
| **Medium** | Stops all pistol and magnum pistol. Generally stops non-AP rifle (**Low-to-Moderate** blunt) and non-AP magnum rifle (**Moderate-to-High** blunt). |
| **High** *(Questionable practicality)* | Stops all pistol, non-AP rifle, low-grade AP rifle, and non-AP magnum rifle rounds. |
| **Very High** *(Impractical)* | Stops all pistol, rifle, and magnum rifle (upper-end Extreme AP magnum rifle may penetrate). Stops non-AP .50 BMG (**Moderate-to-High** blunt). |
| **Extreme** *(Impractical)* | Stops all rifle/magnum rifle AP (**Negligible** blunt; **None** from below) and AP .50 BMG (**Moderate-to-High** blunt). Can stop weakened autocannon (**Lethal** blunt). |

### High-End Composite
*(Higher bulk/inventory loss than metal, lower weight/stamina drain. Lower max plate integrity, capped per-hit integrity loss against non-anti-materiel rounds, plus internal soft backer.)*

| Thickness | Outcome |
| :--- | :--- |
| **Low** | Stops pistol (**Low-to-Moderate** blunt), magnum pistol (**Moderate-to-High** blunt), non-AP rifle (**Moderate-to-High** blunt), and some non-AP magnum rifle (**High-to-Severe** blunt). AP rifle, AP magnum rifle, and overpowered magnum rifle penetrate. |
| **Medium** | Stops pistol (**Low** blunt), magnum pistol (**Low-to-Moderate** blunt), non-AP rifle (**Low-to-Moderate** blunt), and standard magnum rifle (**Moderate-to-High** blunt; overpowered magnum rifle deals **High** blunt). AP rifle and AP magnum rifle penetrate. |
| **High** *(Lower stamina drain than metal, higher inventory loss, similar slowdown)* | Stops AP rifle, all magnum rifle, and non-AP .50 BMG (**Severe** blunt; massive plate damage). Extreme AP rifle/magnum rifle may penetrate depending on premium modifiers. |
| **Very High** *(Moderate stamina drain, heavy inventory loss, high slowdown; higher integrity)* | Stops nearly everything, including AP .50 BMG (**Severe** blunt). Autocannon penetrates (**Lethal**). |
| **Extreme** *(High stamina drain, massive inventory loss, very high slowdown)* | Stops AP .50 BMG (**High** blunt). Can stop autocannon (**Lethal** blunt; massive plate destruction). |

### Ballistic Fibers
| Thickness | Outcome |
| :--- | :--- |
| **Low** | Stops pistol (**Moderate** blunt) and magnum pistol (**High** blunt). High-speed pistol and rifle+ penetrate. |
| **Medium** | Stops pistol and magnum pistol (**Low-to-High** blunt). High-speed pistol may penetrate. Rifle+ penetrate. May stop low-velocity magnum rifle (**Severe** blunt). |
| **High** *(Borderline impractical)* | Stops pistol and magnum pistol (**Low-to-Moderate** blunt). Generally stops high-speed pistol (speed-dependent). Can stop low-velocity magnum rifle (**High-to-Severe** blunt). |
| **Very High** *(Impractical)* | Stops pistol, magnum pistol (**Negligible-to-Moderate** blunt), high-velocity pistol (**Low** blunt), and some rifle rounds. Can stop lower-velocity magnum rifle (**Moderate-to-High** blunt). |
| **Extreme** *(Impractical)* | Stops pistol, magnum pistol, non-AP rifle, and magnum rifle (**High** blunt). May stop .50 BMG (**Lethal** blunt). |

---

## 6. Coverage Defines, Vital Protection & Subarmor Rules
- **Subarmor Field:** Accepts `(type, armor_datum)` where `type` is either `Backer` (sits directly behind a composite plate; does not extend coverage) or `Underlayer` (full underlying armor datum with its own coverage).
- **Stops Vital Hits On:** Indicates the armor covers the vital box on that zone. **Order of Operations:** Always roll the physical hit location first (weighted by SPECIAL stats / targeting), then check if armor covers that location. Does **not** prevent vital hits if the round penetrates the armor.
- **Standardized Coverage Zone Defines:**
  - `UPPER_TORSO_FRONT`, `UPPER_TORSO_BACK`, `UPPER_TORSO_SIDES`
  - `LOWER_TORSO_FRONT`, `LOWER_TORSO_BACK`, `LOWER_TORSO_SIDES`
  - `ARMS`, `LEGS`
  - *Shorthand Aliases:* `UPPER_TORSO` (Front), `LOWER_TORSO` (Front), `BACK_TORSO` (Upper+Lower Back), `SIDES` (Upper+Lower Sides), `ENTIRE_TORSO` (all 6 torso zones), `ENTIRE_BODY` (all zones).

---

## 7. Armor Profiles

| Profile | Composition | Thickness | Subarmor | Coverage | Inventory / Stamina / Slowdown | Stops Vital Hits On |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Leather Armor Mk1** | Leather | Medium | None | Entire Body 100% | Low / Low / Tiny | Entire Body |
| **Leather Armor Mk2** | Leather | High | None | Entire Body 100% | Low / Medium / Low | Entire Body |
| **Combat Armor Mk1** | Composite | Medium | (Backer, armor_datum) | Upper Torso 90%, Lower Torso 50%, Sides 15%, Back Torso 50% | Low / Low / Low | Upper Torso, Lower Torso, Back Torso |
| **Combat Armor Mk2** | Composite | High | (Backer, armor_datum) | Upper Torso 100%, Lower Torso 70%, Sides 30%, Back Torso 90% | Medium / Medium / Low | Upper Torso, Lower Torso, Back Torso |
| **Metal Armor** | Mild Steel | Low | (Underlayer, Leather Armor Mk1) | Upper Torso 70%, Lower Torso 50%, Sides 30%, Back Torso 70% | Low / Medium / Low | Upper Torso, Lower Torso, Back Torso |
| **Metal Armor Mk2** | Mild Steel | Medium | (Underlayer, Leather Armor Mk1) | Upper Torso 70%, Lower Torso 50%, Sides 30%, Back Torso 70% | Low / Medium / Low | Upper Torso, Lower Torso, Back Torso |
| **Metal Armor Mk3** | Mild Steel | High | (Underlayer, Leather Armor Mk2) | Upper Torso 100%, Lower Torso 80%, Sides 50%, Back Torso 90% | Medium / Medium / Medium | Upper Torso, Lower Torso, Sides, Back Torso, Arms, Legs |
| **Metal Armor Reinforced Mk3** | Ballistic Steel | High | (Underlayer, Leather Armor Mk2) | Upper Torso 100%, Lower Torso 100%, Sides 70%, Back Torso 100% | Medium / Medium / Medium | Upper Torso, Lower Torso, Back Torso, Sides, Arms, Legs |
| **Slim Kevlar Vest** | Ballistic Fibers | Low | None | Upper Torso 75%, Lower Torso 0%, Sides 0%, Back Torso 0% | None / None / None | Upper Torso |
| **Kevlar Vest** | Ballistic Fibers | Medium | None | Upper Torso 75%, Lower Torso 0%, Sides 0%, Back Torso 0% | None / None / Low | Upper Torso |
| **Reinforced Kevlar Vest** | Ballistic Fibers | High | None | Upper Torso 75%, Lower Torso 25%, Sides 25%, Back Torso 50% | Low / None / Low | Upper Torso, Lower Torso, Sides, Back Torso |
| **Military Kevlar Vest** | Ballistic Fibers | High | None | Upper Torso 90%, Lower Torso 50%, Sides 50%, Back Torso 75% | Low / Low / None | Upper Torso, Lower Torso, Sides, Back Torso |
| **Full-Body Kevlar Armor** | Ballistic Fibers | High | None | Entire Torso 100%, Legs 75%, Arms 75% | Medium / Low / Medium | Entire Torso, Legs, Arms |
| **Power Armor Underlayer** | Ballistic Fibers | Medium | None | Entire Torso 100%, Legs 100%, Arms 100% | Medium / Low / Medium *(all 3 ignored when worn as PA subarmor)* | Entire Torso, Legs, Arms |
| **Power Armor Underlayer Enhanced** | Ballistic Fibers | Very High | None | Entire Torso 100%, Legs 100%, Arms 100% | Medium / Low / Medium *(all 3 ignored when worn as PA subarmor)* | Entire Torso, Legs, Arms |
| **Power Armor Utility** | Impact-Absorbing Composite | Very High | (Underlayer, Power Armor Underlayer) | Upper Torso Front 100%, Lower Torso 80%, Sides 80%, Back Torso 90%, Arms 75%, Legs 75% | Handled by Power Armor system | Entire Torso, Legs, Arms |
| **Power Armor T-45** | Ballistic Steel | High | (Underlayer, Power Armor Underlayer) | Upper Torso 100%, Lower Torso 85%, Sides 85%, Back Torso 100%, Arms 80%, Legs 80% | Handled by Power Armor system | Entire Torso, Legs, Arms |
| **Power Armor T-51** | Composite | Very High | (Underlayer, Power Armor Underlayer) | Upper Torso 100%, Lower Torso 85%, Sides 85%, Back Torso 100%, Arms 80%, Legs 80% | Handled by Power Armor system | Entire Torso, Legs, Arms |
| **Power Armor Enclave** | Composite | Extreme | (Underlayer, Power Armor Underlayer Enhanced) | Entire Torso 100%, Arms 90%, Legs 90% | Handled by Power Armor system | Entire Torso, Legs, Arms |

---

## 8. Biological Systems & Internal Structures

### Core Model
Biological tissues are modeled as **internal barriers** using the same Material Quality, Thickness, and Integrity stats as armor, scaled to the low end of the global `0–40` Material Quality range.
- **No Surface Armor:** Bones and muscles do not act as surface armor; rounds strike skin first, then pass through internal layers along their trajectory.
- **Integrity vs. Damage:** Fragile organs use **lower max integrity (HP)** and **brittleness** rather than artificial damage multipliers, preserving conservation of energy.
- **Non-Deterministic Disruption:** Hitting a bone is neither strictly good nor strictly bad—it is resolved through the round's energy and structural stability:
  - **Low-power rounds** (e.g., .22 LR, spent pistol rounds) may be **deflected** or stopped by bone, saving deeper vitals.
  - **Fast, light rounds** (e.g., 5.56) may **destabilize, yaw, or fragment** on bone impact, dumping their remaining energy rapidly into the surrounding cavity (causing more localized trauma than a clean pass-through).
  - **Heavy/durable rounds** (e.g., .308, magnum rifle, .50 BMG) smash through bone with minimal disruption.

### Biological Tissue Profiles
| Structure | Material Quality (0–40 Scale) | Thickness | Integrity / Traits | Role in Ballistics |
| :--- | :--- | :--- | :--- | :--- |
| **Muscle** | Low (2–4) | Medium | High integrity; elastic | Absorbs baseline cavity energy; slows low-energy rounds. |
| **Lungs** | Very Low (1–2) | Medium | Low-to-moderate integrity | Air-filled; offers minimal resistance, easily collapsed by cavity trauma. |
| **Liver / Spleen** | Low (3–5) | Medium | **Low integrity; Brittle** | Dense, fluid-filled; ruptures severely under hydrostatic shock / high energy dump. |
| **Standard Bone** (Ribs, Limb Bones) | Low-Mid (5–7) | Low | Moderate integrity; Brittle | Internal obstacle (can be missed). Deflects weak rounds; destabilizes/fragments fast, light rounds. |
| **Skull (Cranium)** | Low-Mid (6–8) | Medium | Moderate integrity; Brittle | **Internal Shell Layer** (~85% head coverage; leaves face/eyes/jaw exposed). Must be penetrated or cracked before a round can reach the brain. |

### Body Mass, Tissue Depth & Overpenetration
A target's physical build (driven by species size—e.g., standard human vs. Super Mutant—and **STR**) determines the **depth and density of internal structures** a penetrating round must travel through. This applies to both unarmored hits and rounds that breach body armor:

- **Slimmer / Low-STR Bodies:** Have thinner, less dense tissue layers. High-energy rounds are more likely to **overpenetrate** cleanly, exiting the body with unused kinetic energy. Because less energy is dumped into the cavity, a non-vital pass-through *may* leave a less immediately incapacitating wound than it would in a denser target.
  - *Guardrail:* This is strictly an emergent physics outcome, **not** a deterministic "low-STR tanking" mechanic. A clean pass-through still shreds any vital organ or major blood vessel in its path, and slimmer targets have no extra integrity/HP to fall back on.
- **Thicker / High-STR & Massive Bodies (e.g., Super Mutants):** Have deeper, denser muscle and bone structures that **intercept penetrating rounds much more heavily**. Rounds lose energy faster, are far less likely to overpenetrate, and dump a larger share of their remaining kinetic energy into the target's tissues.

### SPECIAL Stat Modifiers
- **Strength (STR):** Increases **tissue density and effective thickness** of muscles and bones *without* increasing max integrity (HP). Denser tissue intercepts penetrating rounds more heavily—helping stop weak rounds before they reach deep vitals, but catching more kinetic energy from high-energy rounds that would otherwise overpenetrate a slimmer target.
- **Endurance (END):** Increases **max integrity (HP)** and shock/trauma thresholds across bones, muscles, and organs, making the character genuinely more survivable (and slightly contributing to overall physical resilience/build).
- **Luck (LCK):** Slightly biases the **internal hit-location roll** away from vital organs and major blood vessels (nudging borderline hits toward muscle or non-vital tissue).
- *Guardrail:* This is strictly an emergent physics outcome, **not** a deterministic "low-STR tanking" mechanic. A clean pass-through still inflicts critical organ trauma and rapid internal bleeding on any vital organ or major blood vessel in its path—just without an artificial instant-kill trigger—and slimmer targets have no extra integrity/HP to fall back on.

---

## Implementation Tracker

### Status
- [x] **Phase 0** — Spec saved, codebase audited, plan written (2026-12-02).
- [x] **Phase 1** — Data model: projectile state + ballistic armor datum + coverage zones (2026-12-03, see Phase 1 record).
- [x] **Phase 2** — Location-first hit resolution (zone → facing → coverage roll) (2026-12-03, see Phase 2 record).
- [x] **Phase 3** — Unified armor layer resolver (plate → backer/underlayer → body), blunt trauma, PA rules (2026-12-03, see Phase 3 record).
- [x] **Phase 4** — Unplug stock DD armor + current Mojave worn-armor/PA bullet handling (2026-12-03, see Phase 4 record).
- [x] **Phase 5** — Velocity carry-over across every barrier (walls/cover included) (2026-12-03, see Phase 5 record).
- [x] **Phase 6** — Biology: tissue profiles, skull shell, bone disruption, STR/END/LCK, body depth (2026-12-03, see Phase 6 record; two items flagged, not done).
- [x] **Phase 7** — Ammo retune to round classes; armor profiles applied to item types (2026-12-03, see Phase 7 record).
- [ ] **Phase 8** — Verification: 50-shot averages + variance vs §4/§5/§8, energy-conservation assert, compile, boot, runtime log (first run 2026-12-03, see Phase 8 record; findings await the user).

Spec housekeeping on save: the pasted §8 had the "Body Mass, Tissue Depth & Overpenetration" subsection twice
(identical) and a stray code fence after §7; both removed. §7 profiles were converted to one table, content unchanged.

### Audit findings

**The pipeline already exists and is mostly the right shape (keep it).**
`code/modules/projectiles/projectile.dm:514` routes every hit through `penetrating_hit()`
(`mojave/__DEFINES/bullet_math.dm:596`); `:428` routes walls/structures/machinery through `hitbox_impact()` first
(ricochet / fragmentation). Each target reports a stop fraction (`get_bullet_transfer_fraction()`), takes its share,
and the remainder flies on via `BULLET_ACT_FORCE_PIERCE`. `damage` is the round's energy budget and is never increased;
fragments split what's left. Bullet integrity (`getBIntegrity()`/`adjustIntegrity()`) already persists between
barriers, so deformation carries over. This is the §1 "holistic pipeline" — it gets extended, not replaced.

**Round physics today** (`bullet_math.dm:425-469`):
- Energy = `damage`. Velocity = `BULLET_SPEED_BASELINE / speed` (clamped 0.3–3). Mass = `bullet_mass` (1–8).
  Width = `bullet_width`. Construction = `bulletTipType` × own PUNCTURE rating (sqrt-compressed) × integrity ratio.
- Penetration power = `damage × velocity × hardness`. Barrier stopping power = `armor rating × 1.75`, inflated
  by `(needed_v / v)²` for slow rounds vs hard armor (`ms13_armor_stopping_power()`).
- **Gap (§1 velocity carry-over):** velocity never drops when a round loses energy through a barrier; only `damage`
  drops. Ricochets are the only speed loss.
- **Gap:** one scalar armor rating — no separate Material Quality vs Thickness, so §2 "overthickness" and the
  per-material behaviour of §5 can't emerge.

**Worn armor today** (`bullet_penetration.dm:119-160`, `human_armor.dm`):
- Non-PA: reads DD `getarmor(limb, PUNCTURE)` (the stock `armor` datum, `MS13_ARMOR_*` tiers in
  `mojave/__DEFINES/armor.dm`) into the same stopping-power maths. Stopped → backface `0.22 × remaining ×
  sqrt(power/stop)`; penetrated → magic `× 0.84` and a fixed `armor ≥ 20` deform threshold. These constants are
  the kind of hand-tuned overrides §0.5 forbids.
- PA: per-zone plate (`module_armor[zone]`) uses *subarmor* DT (`get_subarmor_dt_reduction()`) as its rating; if
  it stops the round, `apply_damage()` override in `human_armor.dm:10-43` routes the hit to the plate and the wearer
  takes 0 (already matches §2 PA no-blunt, but no autocannon exception).
- Coverage is DD `body_parts_covered` bitflags per limb — all-or-nothing per bodypart, no front/back/sides, no %.
- No backer/underlayer concept; armor layers are just whichever clothing `clothingonpart()` returns.

**Stock DD armor still in the bullet path** (to unplug, §1):
- `bullet_act()` → `check_projectile_armor()` → `run_armor_check()` (`code/modules/mob/living/living_defense.dm:2,78,88`)
  computes `blocked`, passed into `apply_damage()`. Currently neutralised only when `bullet_worn_armor_resolved`
  and only for humans.
- `finish_bullet_hit()` (`bullet_penetration.dm:231-257`) still re-applies DD DR% + subarmor DT to organ damage when
  armor wasn't resolved physically (PA path).
- `human_defense.dm:99` `check_block()` can still block projectiles (shields/parry) — not armor; leave alone.
- Non-human mobs: `natural_armor.dm` already skips while `resolving_bullet_hit`; simple mobs use `bullet_min_absorb`.

**Biology today** (`bullet_penetration.dm:162-210`, `mojave/code/modules/surgery/organs/`):
- Every round crosses the limb's `soft_tissue_armor` (skin/fat), then organs rolled by `bullet_hit_chance`, sorted by
  `bullet_depth` (outer → inner). Each layer soaks `stop / (stop + remaining × v × hardness)` and deforms the round.
  Organ armor = PUNCTURE in `TYPEINFO_DEF` (brain 18, heart 28, liver 30, lungs 10, bone 38, skull 17, …).
  This is already "tissue as internal barriers" — keep it, re-express in quality/thickness terms.
- Skull: `bone/head` `bullet_hit_chance = 85` — already the §8 85% shell, but it's rolled independently of brain
  (70%), so a round can reach the brain without crossing skull. Needs ordering: brain only reachable behind skull roll.
- Bone disruption: emergent via `get_destabilisation_factor()` (v / mass) + deform; no deflection outcome.
- `bullet_width` adds a flat pass-through dump (`(width-1) × 0.4`) — a tuned shortcut, revisit under Phase 6.
- **No spleen organ exists.** Liver only.
- **STR:** `get_strength_density()` (`muscle.dm:181`) scales muscle/bone soak — matches §8 — **but**
  `update_strength_density()` (`muscle.dm:187`) also scales their `maxHealth`, which §8 forbids.
- **END:** no ballistic/organ-HP hook. **LCK:** no internal hit-location hook (only gun jam chance, `gun.dm:501`).
- **Species size:** no Super Mutant species exists in `mojave/`; no body-depth var.

**Ammo vs §4 round classes** (`mojave/items/guns/projectiles/*.dm`):
- Standard pistol: .22 (30 dmg), 9mm (40), 10mm (25), .45 ACP (**60 = `MAGNUM_DAMAGE`** — energy of a magnum;
  out of class). Magnum pistol: .44 (60), .357 (50), 12.7mm (40–45).
- Light rifle: 5.56 (50). Standard/heavy rifle: 7.62 (70), .308 (80), .45-70 (80).
- **Magnum rifle: no round exists.** Anti-materiel: .50 BMG (150, mass 8) plus a duplicate legacy
  `/obj/projectile/bullet/bmg50` (60 dmg). Autocannon: `vehicle_autocannon` (`vehicle_parts.dm:565`).
- Gauss 2mm (200 dmg, mass 1) and shotgun pellets/slug don't map to a §4 class.

**Armor items vs §7 profiles** (`mojave/items/clothing/suits/armor.dm`, `.../spacesuits/power_armor*.dm`):
| §7 profile | Existing type |
| :--- | :--- |
| Leather Mk1 / Mk2 | `leatherarmor` / `leatherarmor/reinforced` |
| Combat Mk1 / Mk2 | `combat` / `combat/advanced` |
| Metal / Mk2 / Mk3 | `metal` / `metal/reinforced` / `metal/heavy` |
| Metal Reinforced Mk3 | **none** |
| Slim Kevlar / Kevlar / Military Kevlar | `vest/civilian`? / `vest`? / `vest/military` |
| Reinforced Kevlar, Full-Body Kevlar | **none** |
| PA Underlayer / Enhanced | **none** (PA suit carries its own `subarmor`) |
| PA Utility / T-45 / T-51 / Enclave | `power_armor/utility` / `t45` / `t51` / `advanced`? |
~30 other suits (NCR, Legion ×12, riot, tesla, BoS, ranger, kit, tire, vaultvan, snowcrest, …) have no §7 profile;
per D4 they get judged values in Phase 7, recorded in a table here.

**Test/verification assets already present:** `ballistics_rig_test.dm` (real projectiles on real tiles, writes
`data/ballistics_rig_report.md`), admin Firing Range (`firing_range.dm` + `MS13FiringRange.jsx`, per-shot logging),
`ms13_armor_ratings` / `ms13_bullet_worn_armor` / `bullet_barrier_penetration` unit tests. Phase 8 extends the rig
to 50-shot batches with mean/min/max per §4/§5 cell; the old range-check tests get rewritten against the new tables.

### Affected files
Core (log in `mojave/__DEFINES/MODIFIED_FILES_LIST.dm` if touched): `code/modules/mob/living/living_defense.dm`
(bullet armor check), `code/modules/unit_tests/bullet_penetration_ms13.dm`.
Mojave: `__DEFINES/bullet_math.dm`, `__DEFINES/armor.dm`, `mob/living/carbon/human/bullet_penetration.dm`,
`human_armor.dm`, `surgery/organs/{muscle,bone}.dm`, `items/guns/projectiles/*.dm`, `items/clothing/suits/armor.dm`,
`clothing/spacesuits/power_armor*.dm`, `projectiles/ballistics_rig_test.dm`, `firing_range/firing_range.dm`.
New: one ballistic-armor datum file (+ material table) under `mojave/code/modules/projectiles/`.

### Phased plan
1. **Data model.** `/datum/ballistic_armor`: `composition` (material datum: hardness, density, brittleness,
   per-hit integrity cap), `quality` 0–40, `thickness` (mm; tier defines LOW…EXTREME per material), `integrity`,
   `coverage` (zone → %), `vital_zones`, `subarmor` (`BACKER`/`UNDERLAYER`, datum). Zone + alias defines from §6.
   Projectile gains nothing new except a velocity that can drop (Phase 5); energy stays `damage` (see D1).
2. **Location first.** Bodypart from existing `get_zone_with_miss_chance()`; facing (front/back/side) from
   projectile angle vs target `dir`; chest → UPPER_TORSO_*, groin → LOWER_TORSO_*; roll coverage %.
3. **Layer resolver.** One proc resolves a `/datum/ballistic_armor` against the round: stopping power from
   quality × thickness × velocity requirement (replacing the single PUNCTURE rating); penetrate → carry energy,
   velocity, integrity into the next layer (backer/underlayer, then body); stop → blunt trauma from the energy that
   reached the wearer through the plate (PA grounds to plate damage; autocannon+ exception via round energy, not
   type check). Brittleness and composite per-hit cap scale plate integrity loss only.
4. **Unplug.** Remove worn-armor block in `get_bullet_transfer_fraction()`, PA branch, `finish_bullet_hit()` DR/DT
   re-application, `apply_damage()` PA reroute for bullets, and `run_armor_check()` for overpenetrating bullets.
5. **Velocity carry-over.** After each barrier, `speed` updated so `v_new = v × sqrt(E_new / E_old)` — walls,
   cover, armor, and tissue alike, inside `penetrating_hit()` (one place).
6. **Biology.** Re-express `soft_tissue_armor` + organ PUNCTURE as quality/thickness; skull shell gates brain;
   bone deflect/destabilise from velocity/mass/integrity; STR → density only; END → organ/bone/muscle max HP; LCK →
   vital-organ hit-chance bias; species `body_depth` var (default 1).
7. **Tuning.** Ammo physics vars to land each round in its §4 class; ballistic datums on every armor item (D4).
8. **Verify.** Rig batches vs every §4/§5 cell, energy-in ≥ energy-out assert per shot, compile 0 errors,
   boot, 0 `Runtime in`.

### Decisions
Approved 2026-12-02:
- **D1 — Energy unit: damage units.** `damage` stays the round's energy budget (the §3 blunt scale is in damage
  points); velocity from `speed`, mass from `bullet_mass`. No joule/gram conversion layer.
- **D2 — Unplug scope: bullets only.** Solid overpenetrating rounds use the new system; melee, lasers and plasma keep
  DD armor/subarmor until they get their own spec.
- **D3 — STR/END: move max-HP scaling to END.** STR only raises tissue density/effective thickness; END raises
  bone/muscle/organ max HP. Applies game-wide (melee bone breaks included).
- **D4 — §7 profiles are a guide, not a closed list.** They illustrate how each material behaves. Every armor item
  (including the ~30 unprofiled suits) gets a composition/quality/thickness/coverage chosen by judgment to fit its
  look and tier; no new item types are required just to mirror §7 names. PA underlayers exist as data on the suits.

Adopted defaults, not yet confirmed (flag if wrong):
- **D5 — Head/helmets.** §6 zones omit the head. Recommendation: add a `HEAD` zone so helmets use the same datum.
- **D6 — "Stops Vital Hits On".** Reading: when armor covering a listed zone *stops* the round, blunt trauma goes to
  soft tissue only (never vital organs); in an unlisted-but-covered zone, a stopped round's blunt may still reach
  organs. Confirm.
- **D7 — Inventory/stamina reduction.** No armor-driven inventory system exists. Recommendation: out of scope for this
  overhaul; keep existing `slowdown`.
- **D8 — Missing content.** No magnum-rifle round, no spleen, no Super Mutant species. Recommendation: liver stands in
  for liver/spleen; body-depth hook added but no new species; magnum rifle class tested with a test-only round until
  a real one is added.

### Phase 1 record (2026-12-03)
Files: `mojave/code/modules/projectiles/ballistic_armor.dm` (new), zone/tier/constant defines appended to
`mojave/__DEFINES/armor.dm`. Not wired into hits yet (Phase 3); nothing in game behaves differently.

**Layer model.** A `/datum/ballistic_armor` is a material + quality (0–40) + thickness tier (1–5) + integrity +
coverage (zone/alias → %) + vital zones + optional subarmor (`BA_SUBARMOR_BACKER` / `BA_SUBARMOR_UNDERLAYER`) +
`grounds_blunt` (power armor). Zones are strings; §6 aliases expand on `New()` (`BA_ENTIRE_BODY` = torso, arms, legs;
heads are `BA_HEAD`, for helmets, per D5).
- Round power `P = 100 × (bullet_mass × v² / bullet_width)^0.6 × v^velocity_exponent × min(1, h / material.hardness)^softness_exponent`,
  `v = get_velocity()`, `h = get_own_hardness_ratio()` (already includes the round's own integrity, so a round
  mangled by an earlier layer arrives softer).
- Resistance `R = quality × resistance_coeff × tier_mm[thickness]^thickness_exponent × (0.25 + 0.75 × integrity ratio)`.
  *(Revised 2026-12-03: thickness tiers are real millimetres for every material, per the user; was a fitted
  per-tier resistance list.)*
- Per shot, `P` gets ×N(1, 0.12) (clamped 0.6–1.4) — the single-shot variance behind §5's "may/sometimes".
- `P < R`: stopped. Blow to the wearer `= damage × blunt_transfer × (P/R)^blunt_exponent`; the armor absorbs the
  rest. `grounds_blunt` zeroes the blow below `MS13_BALLISTIC_VEHICLE_KE` (60, mass × v²; autocannon ~100–156,
  .50 BMG ~32).
- `P ≥ R`: through. It loses `damage × (R/P)^loss_exponent`, slows to match (`spend_energy()`: speed ∝ √energy),
  and is deformed by `MS13_BULLET_DEFORM × share lost × round_deform × destabilisation`.
- Integrity loss = absorbed × brittleness, capped per hit at `per_hit_integrity_cap × max` below
  `MS13_BALLISTIC_ANTI_MATERIEL_KE` (20). Energy out never exceeds energy in.

**Material constants** (fitted with thickness held at the mm below, see below):
| Material | default Q | tiers (mm) | coeff | thickness exp | v exp | hardness | soft exp | blunt t | blunt exp | loss exp |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Leather | 4 | 6.5 / 12 / 18 / 26 / 80 (spec) | 0.511 | 1.04 | +0.14 | 0.67 | 4 | 0.24 | 0.86 | 1 |
| Ballistic fiber | 9 | 4 / 8 / 12 / 18 / 30 | 8.18 | 0.75 | +1.29 | 0.75 | 4 | 0.41 | 0.30 | 4 |
| Mild steel | 13 | 2 / 4 / 8 / 14 / 30 | 1.587 | 0.89 | −0.63 | 2.25 | 0.65 | 0.18 | 1.36 | 1.74 |
| Ballistic steel | 25 | 3 / 6.5 / 10 / 25 / 40 | 0.0853 | 1.45 | −1.2 | 2.25 | 2.48 | 0.37 | 1.19 | 4 |
| Composite | 32 | 8 / 12 / 20 / 45 / 55 | 0.0703 | 1.36 | −0.97 | 1.98 | 2.32 | 0.35 | 0.60 | 4 |
| Impact composite | 28 | (composite) | | | | | | 0.3 | | |
Resistance at default quality, Low → Extreme: leather 14 / 27 / 41 / 61 / 195; fiber 208 / 350 / 475 / 643 / 944;
mild 38 / 71 / 131 / 216 / 426; ballistic steel 10 / 32 / 60 / 227 / 449; composite 38 / 66 / 132 / 399 / 524
(a 9mm's power is ~90 before material terms, a .50 BMG's ~630).
Integrity/brittleness/deform (not fitted, first guesses for Phase 8): integrity per tier leather 40, fiber 40, mild 60,
ballistic steel 80, composite 30; brittleness 0.5 / 0.6 / 0.4 / 0.25 / 1.2 (impact 0.8); composite per-hit cap 15%;
round_deform 0.2 / 0.3 / 0.7 / 1.0 / 1.5.

**Reference rounds the fit assumes** — Phase 7 sets the real ammo to these (energy `damage`, v = 1/`speed`,
`bullet_mass`, `bullet_width`, hardness h):
| Round | E | v | mass | width | h | | Round | E | v | mass | width | h |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| .22 | 25 | 1.1 | 0.25 | 0.95 | 0.7 | | .308 / AP | 80 | 1.67 | 2.3 | 1.15 | 1.0 / 1.7 |
| 9mm (junk) | 40 (35) | 1.1 (1.0) | 0.85 | 1.2 | 0.9 | | .45-70 | 80 | 1.43 | 2.0 | 1.3 | 0.9 |
| .45 ACP (junk) | 45 (40) | 0.9 (0.85) | 1.5 | 1.3 | 0.8 | | magnum rifle / AP | 110 | 1.85 | 2.9 | 1.15 | 1.1 / 1.7 |
| high-speed pistol | 35 | 2.0 | 0.3 | 1.0 | 1.1 | | magnum rifle, low v | 100 | 1.5 | 2.9 | 1.15 | 1.1 |
| .44 Magnum | 60 | 1.25 | 1.75 | 1.3 | 0.9 | | .50 BMG / AP | 150 | 1.67 | 11.5 | 1.5 | 1.2 / 2.2 |
| 5.56 / AP | 50 | 2.0 | 0.8 | 1.0 | 1.1 / 1.7 | | autocannon | 240 | 2.5 | 25 | 2.0 | 2.5 |
Notable changes from today's ammo: .45 ACP 60 → 45 energy (it sits at magnum energy now), `bullet_mass` becomes
weight (.50 BMG 8 → 11.5, 5.56 3 → 0.8), .44 hardness drops from AP-like 1.63 to 0.9 (`HIGH_CAL_PISTOL`).

**How the constants were found.** Every §5 cell was encoded as stop / penetrate / borderline, with its blunt or
disruption band, for the rounds above (193 cells). With each material's mm tiers held fixed, a per-material
least-squares fit (`tools/ballistics_fit/fit.py`) set `resistance_coeff`, `thickness_exponent` and the other material
exponents. `python tools/ballistics_fit/check.py` re-checks every cell against the rounded constants; run it after any
change to the reference rounds or constants.

**Thickness exponents.** Real perforation energy grows faster than linearly with plate thickness for hard plate
(de Marre: ~1.4–2), which is what the fit found for ballistic steel (1.45) and composite (1.36). Leather came out
linear (1.04). Mild steel came out at 0.89: §5 has 2mm mild steel already troubling a .22 while 30mm only just
lets an AP .50 through, and a steeper exponent can't fit both ends with those mm. Fiber came out at 0.75, the same
squeeze between its thin Low and Medium tiers (below).

**Target changes (user-directed, 2026-12-03):** Extreme ballistic steel and Extreme composite should only barely stop
their top threats ("it's not supposed to really properly stop it"). The AP .50 BMG cells there went from "stop" to
"borderline", and those cells and the weakened-autocannon cells were weighted ×4 in the fit. Result (power/resistance,
over 1 = through): ballistic steel Extreme vs weakened autocannon 1.01 (variance decides), vs AP .50 0.72; composite
Extreme vs weakened autocannon 1.02, vs AP .50 0.73. AP .50 can't be borderline at Extreme composite: §5 has Very
High (45mm) stop it and Extreme is only 10mm thicker, so Very High sits at 0.96 (only just stops) and Extreme stops it
outright. Plate integrity loss is uncapped for anti-materiel energy, so those hits wear the plate hard.

**§5 cells that flip with the mm tiers (2 of 193, both fiber, flagged for the user):**
- Fiber **Low (4mm) vs .44 Magnum**: §5 says stops (High blow). Now power = resistance (1.00): stops about half the
  time with variance, otherwise goes through badly mangled.
- Fiber **Medium (8mm) vs .45-70**: §5 says rifle+ penetrates. Now stopped (0.90, blow ~32), and goes through only on a
  high variance roll.
  With 4 and 8mm both can't hold: the .45-70 has only 1.5× the .44's power against fiber, so Medium could be at most
  1.5× Low, which needs a thickness exponent under 0.6. Weighting these two in the fit made every other fiber cell
  worse. **Accepted by the user (2026-12-03):** Low sometimes letting a .44 through is fine, and so is Medium
  stopping a slow .45-70 as long as the blow is heavy. The stopped .45-70 lands ~32 against a 9mm's ~12. The
  in-game .45-70 (v 1.67, mass 4) gets through Medium 49 times in 50 and through High about 2 in 3.

**Autocannon and tank shells (user-directed, 2026-12-03):** "buff it if it feels low compared to .50 BMG". The
in-game 30mm inherited the .50's mass 8 and width 1.5, so power armor grounded it (mass × v² = 50, under 60) and on
bare flesh it did no more than a .50 (~94 vs ~93). Tank AP shells and sabot darts had the default mass 3 and width
1: T-51 stopped all of them cold, and bare flesh took 7–12 while 95% of the shell flew on. They now carry mass and
width on the same squashed scale as small arms (roughly mass ∝ real mass^0.35 and width +0.5 per doubling of
calibre from 5.6mm): 30mm 25 / 2.0, 76mm AP 67 / 2.9, 76mm sabot 40 / 2.0, 122mm AP 108 / 3.2, 122mm sabot 61 / 2.2.
The 30mm's energy went 180 → 240 (reference round too), which puts a stopped shell's blow in Lethal (~78–89 at the
Extreme limit) without touching any stop/penetrate cell. Average body damage on a bare chest, 20 shots: .50 BMG ~93
(~100 at its reference weight), 30mm ~180, 76mm sabot ~190, 76mm AP ~250, 122mm sabot ~325, 122mm AP ~395. Through
T-51: 30mm ~130 (gets through 17 in 20), tank shells within 5% of bare. HE and HEAT shells are unchanged; their
blast and jet do the work. The 30mm keeps its non-AP hardness rating (`GIANT_CAL_RIFLE`, ~1.9 against the
reference 2.5), which also feeds vehicle armor; it only matters against ballistic steel.
**Residuals and tradeoffs (flagged, not hidden):**
- ~~A weakened autocannon shell that Extreme composite or steel does stop lands a ~56–66 blow~~: fixed by the 30mm's
  240 energy (above). The unit test uses grade-40 Extreme composite so the shell is reliably stopped, and asserts
  Lethal (72+); it lands ~74.
- Against steel and composite the fit makes velocity nearly neutral (v exponent ≈ −1.2 against the 1.2 built into
  energy): weight and hardness decide, matching §5 (non-AP rifles stopped, AP and .50 through). Against fibers speed
  dominates (cut by fast rounds), as §5's fiber rows require.
- Steel and composite resistance still climbs steeply across tiers (Extreme ≈ 14–45× Low): partly the mm spread the
  user set, partly the thickness exponent above.
- Remaining blow/disruption misses are within a few points of their §3 band (e.g. fiber-Low 9mm blow 13 vs 14–22,
  mild-High .44 / 5.56 blows 5 vs 6–22, mild-Extreme AP magnum rifle blow 7 vs 1–5). Phase 8 checks them with real shots and variance.

### Phase 2 record (2026-12-03)
Added to `ballistic_armor.dm`; still not wired into hits (Phase 3 calls these).
- **Bodypart first.** The bodypart comes from the existing aim + miss roll (`get_zone_with_miss_chance()` in
  `projectile.dm`), unchanged. `get_ballistic_zone(part, P)` then maps it: head → `BA_HEAD`, arms → `BA_ARMS`,
  legs → `BA_LEGS`, chest → a torso zone.
- **Upper vs lower torso.** *(Superseded by the lower torso hit location below.)* DD has no groin bodypart, and the
  miss roll turns a groin aim into chest (`deprecise_zone()`); Phase 2 first split torso hits inside the zone mapping.
- **Facing.** The round comes from the opposite of its heading (`P.Angle + 180`); within 60° of where the wearer faces
  is front, within 60° of behind is back, the rest sides (`MS13_BALLISTIC_FRONT_ARC`). Sides are 1/3 of directions.
  Facing is the mob's `dir`; lying down isn't treated differently yet.
- **Coverage.** `covers(zone)` rolls the armor's coverage % for that zone; `guards_vitals(zone)` reads vital zones.
  Coverage is rolled only after the location, as §6 requires.
- Test `ms13_ballistic_zones`: facing from six headings, limb/head mapping, the torso split over 200 rolls, alias
  expansion and coverage rolls. SPECIAL weighting of the location stays with the existing aim code; Luck's bias of the
  internal hit is Phase 6.

### Lower torso hit location (2026-12-03, requested after Phase 2)
DD already has the groin as an aim target (`BODY_ZONE_PRECISE_GROIN`, keybind included) and a clothing coverage flag
(`GROIN` in `body_parts_covered`), and the appendix lives there (`zone = BODY_ZONE_PRECISE_GROIN`). What it lacks is
a groin *bodypart*: hits land on the chest bodypart, and `get_zone_with_miss_chance()` turns a groin aim into chest.
A separate bodypart (own sprite, dismemberment, surgery, HUD, damage overlays) would touch most of the body code, so
the lower torso is a **hit location on the torso** instead, carried through the whole hit:
- `settle_torso_zone()` (`bullet_math.dm`, start of `penetrating_hit()`): a chest hit becomes
  `BODY_ZONE_PRECISE_GROIN` 75% of the time when aimed there, 25% otherwise. Everything downstream already handles
  that precise zone (damage still lands on the chest bodypart).
- Organs carry `bullet_torso_zone`: heart and lungs upper; liver, stomach, kidneys and appendix lower; muscle, bone,
  vessels and nerves span both. A round only crosses, and splashes into, organs in the half it hit. Hit chances were
  raised to match (lungs 60, heart 20, liver 35, stomach 35, kidneys 15, appendix 5; Phase 6 retunes).
- `get_ballistic_zone()` reads the settled zone: groin → `BA_LOWER_TORSO_*`, chest → `BA_UPPER_TORSO_*`.
- Combat logs say "lower torso". Melee is untouched (D2).

### Phase 3 record (2026-12-03)
Bullets hitting a human now go armor → body in one pass (`get_bullet_transfer_fraction()`, `bullet_penetration.dm`):
1. Location: settled def_zone → `get_ballistic_zone()`.
2. Layers, outermost first (`get_ballistic_layers()`): the power armor plate for that bodypart, then every worn
   clothing item covering the bodypart (`clothingonpart()` order: head, mask, suit, uniform, …) that has a
   `ballistic_armor`. Items create their datum the first time a round meets them (`/obj/item/get_ballistic_armor()`).
3. Each layer: roll coverage → gap (only an underlayer still gets its own roll) or `resolve()`; through → its
   subarmor (backer behind the plate, or underlayer with its own coverage) → next item.
4. Stopped: the blow is applied as blunt (round's sharpness and embedding cleared) to the limb. Where the stopping
   layer guards the vitals on that zone, the whole blow stays in the flesh; otherwise half of it
   (`MS13_BALLISTIC_VITAL_BLUNT_SHARE`) goes into one organ behind, weighted by hit chance (D6).
5. Through: the round enters the body with its reduced energy, lower speed and deformation (the existing tissue
   model, unchanged), then its energy and speed are restored for the exit, as before (Phase 5 carries speed on).
   What armor absorbed counts as stopped by the target but is never body damage.
- **Wear goes onto the worn item.** A layer's integrity loss is applied as the same share of the item's own
  `atom_integrity` (`take_damage()`, no armor flag), so armor that wears out breaks, shreds and repairs through DD's
  existing clothing/power-armor systems. Backers, the leather under metal plates and the power armor underlayer keep
  their own integrity (`uses_holder_integrity = FALSE`).
- **Power armor:** each plate part carries its model's datum (`grounds_blunt`); the frame suit carries the
  underlayer (`pa_underlayer`, `enhanced` for the advanced/Enclave suit), so the underlayer still protects when a
  plate is gone. Head coverage 100 added to PA profiles (§7 lists none; D5).
- **Profiles defined** (`ballistic_armor.dm`): every §7 profile. **Mapped to items:** leather armor (Mk1),
  reinforced leather (Mk2), combat (Mk1), advanced combat (Mk2), metal / reinforced / heavy (Metal, Mk2, Mk3),
  vest (Kevlar), civilian vest (Slim Kevlar), military vest (Military Kevlar), all 24 T-45/T-51/advanced/utility PA
  parts, PA frames. Subtypes inherit (e.g. `combat/enforcer`, `vest/bos`).
- **⚠ Gap until Phase 7:** every armor item *without* a `ballistic_armor` now gives **no** protection against
  bullets, because the old worn-armor path is gone for humans: NCR, Legion, riot, tesla, kit, tire, vault/van,
  scribe, assassin, head paladin, fire/rad suits, **all helmets**, boots and gloves. Subtypes of mapped items
  (`combat/*`, `vest/*`, `metal/*`) inherit theirs. Melee/laser armor is unchanged (D2).
- Old pieces now dead for bullets, removed in Phase 4: `power_armor_stopped_bullet`, the DR/DT re-application in
  `finish_bullet_hit()`, the PA reroute in `apply_damage()` for bullets, `run_armor_check()` in `bullet_act()`.
- Tests: `ms13_power_armor_stops_rounds` (T-51 grounds 9mm/.308/.50 with no body damage and wears; the in-game
  30mm and 76mm AP shells hurt the wearer) and `ms13_bullet_worn_armor` (combat armor stops a 9mm with a 1–12 blow and no organ
  damage and wears; AP .308 gets through with energy conserved; a chest-only vest ignores a lower torso hit)
  replace the old range checks, which encoded the previous system's numbers. Both use the reference rounds
  (`GLOB.ms13_reference_rounds`) since the real ammo isn't retuned yet.
- Pre-existing, not from this work: `ms13_armor_ratings` fails on `.357 HV` and `.44 HV` (uncommitted ammo speed
  edits outran the wall rating table), and the `ms13_bullet_test_crate` in `bullet_math.dm` still declares `armor` as
  a list ("Legacy armor definition" stack trace).

### Phase 4 record (2026-12-03)

Every solid round that resolves through `penetrating_hit()` now meets armor exactly once, in
`get_bullet_transfer_fraction()`. While `resolving_bullet_hit` is set nothing downstream reduces it again:
- `/mob/living/check_projectile_armor()` returns 0 (`living_armor.dm`). This covers `run_armor_check()` in both
  `bullet_act()`s, so stock DR% no longer cuts the damage, the stun effects or the on-hit armor messages, for humans
  and creatures alike.
- `apply_damage()` skips subarmor DT (`code/modules/mob/living/damage_procs.dm`, one condition) and the human
  override skips the power armor reroute (`human_armor.dm`).
- Removed: `power_armor_stopped_bullet`, `bullet_worn_armor_resolved`, the DR/DT re-application on organs in
  `finish_bullet_hit()`, and `finish_bullet_hit()`'s "stopped after all" return value, which only the PA reroute used.

**Creatures (flagged: a balance change).** A creature's stock `PUNCTURE` armor was its stopping power in the
pipeline *and* cut the damage again through DR% and DT. Removing the second cut showed the first was wrong: everything
the hide stopped was counted as damage to the flesh, as if it had gone in (sentry bot vs .308: 68 against a
mongrel's 44). Now (`bullet_math.dm`) the hide stops its share first, then the flesh takes its usual share of what
got through. What the hide stopped reaches the creature only as a blow: `MS13_BULLET_HIDE_BLUNT` (0.3, the
middle of the worn materials' blunt transfer). A round the hide stops outright lands that blow, falling off with how
far short it fell, the same as walls. The blow is continuous across the stop/penetrate line. Unarmored creatures are
unchanged.

**Fumbles are intended (user, 2026-12-03).** Armor isn't meant only to reduce damage. A round that would have
overpenetrated with energy to spare can be fumbled by armor and stay in, and that can hurt more. But it hurts more
only by the extra energy it leaves behind: "keeping it inside shouldn't do more damage just because it's inside, it
should depend on how much energy its actually putting into the body." Audited:
- **Creatures.** The flesh takes exactly what passed the hide and stopped there, plus the hide's blow share.
- **Humans.** Limb plus organ damage equals what stopped in the body, to within 0.1 rounding (instrumented .308, .50
  and 30mm hits).
- **The leftover rule.** Under `MS13_BULLET_OVERPEN_MIN_REMAINING` (10) the round stays in, and the last layer takes
  exactly that remainder, never more.

The one extra is DD's fracture bridge: a big limb hit breaks the bone, which sets the bone organ to full damage (50).
That's the bone's broken state, not health (health counts limb brute only), and it stacks on the share the round
already gave the bone. Left for Phase 6 (bone deflection), where the two break systems meet.

Average damage, 10 shots each (before → after):

| Creature (armor) | 9mm | .308 | .50 BMG |
| :--- | :--- | :--- | :--- |
| Mongrel (none) | 22 → 22 | 44 → 44 | 82.5 → 82.5 |
| Radscorpion (handguns − 10) | 28 → 12 | 31 → 35 | 58 → 78 |
| Yao guai, assaultron (handguns) | 21–24 → 3.4 | 24–27 → 33 | 47–50 → 77 |
| Sentry bot, hulk (magnums) | 12–16 → 0.7 | 23–27 → 32 | 29–33 → 74 |

Pistols bounce off armor rated against them, and the .50 does what it's for. Rifles are fumbled by these hides: they
stay in more often, so they do a little more than before. These creatures
keep their stock armor numbers as their hide, and the user tunes them; they get no ballistic datum (§8 has no
creature profiles).

**Not changed:**
- Fragments and other `simple_bullet` rounds never enter the pipeline. They still use stock armor and, against
  power armor, the PA reroute.
- Lasers and other non-solid projectiles keep DD armor (D2).
- The blood splatter in `projectile.dm` is still suppressed for anyone in power armor (an old fix for the reroute).
  So a shell that gets through the plate doesn't splatter, and a round stopped by worn armor still does. Cosmetic;
  for Phase 8.

**Tests:**
- New `ms13_creature_bullet_armor`: bare and plated test mongrels never take more from a 9mm, .308 or .50 than the
  energy left in them. That's energy in, minus what carried on, minus what the hide absorbed, plus the hide's blow
  share. A round the plating stops outright lands at most 30% of its energy. The test mongrel gained
  `PUNCTURE = ARMOR_HANDGUNS`. (An earlier draft asserted "plated never takes more than bare", which wrongly ruled
  out fumbles.)
- Humans are covered by the existing `bullet_damage_conservation`: body damage plus leftover never exceeds what
  reached the body.
- `ms13_firing_range` expected a .50 BMG to get through T-51, the old system's result, which Phase 3 broke. It now
  fires the 30mm.
- Focused runs: all ballistics, creature-armor, range, mech, sentry bot, wildlife and rig tests pass. The exception
  is `ms13_armor_ratings` (pre-existing, above). `ms13_mob_packs` (follower wake) and `ms13_hive_combat/bomber_breach`
  each failed once and passed on a rerun; they don't involve bullets.

### Phase 5 record (2026-12-03)

A round now comes out of everything it gets through slower: `v_new = v × sqrt(E_new / E_old)`. That's one call to
`spend_energy()` in `penetrating_hit()` (`bullet_math.dm`), for the energy the target stopped. It covers every wall,
structure, cover piece, vehicle wall, locker, mech, creature and body, since every solid round's pass-through goes
through there.
- **Armor layers.** These already slowed the round as it went (`resolve()` → `spend_energy()`), so the body model sees
  the slowed round. `get_bullet_transfer_fraction()` still puts the incoming energy and speed back at the end, and
  `penetrating_hit()` takes the whole hit's loss out once (the old Phase 5 `ponytail:` is gone). Taking the square
  root in steps or all at once gives the same speed.
- **Barrier deformation.** Still worked out from the speed the round hit at; it slows afterwards.
- **Slowest a round gets.** `spend_energy()` caps `speed` at `BULLET_THRESHOLD_TOOSLOW` (velocity 0.5), the same limit
  ricochets use, short of deleting the round. A round that slow has usually dropped under
  `MS13_BULLET_OVERPEN_MIN_REMAINING` (10) and stayed in what it hit anyway.
- **Effect.** A slower round has less penetration power (`damage × v × hardness`) against whatever comes next. Second
  walls, and bodies behind cover, now take a larger share of what reaches them, and stop it sooner.

**Not changed:** ricochets (already lose 10% speed each), fragments (spawn with their own speed penalty), lasers
(no pass-through except vehicle walls, where `spend_energy()` changes nothing that matters: beams are hitscan).

**Tests:**
- New `ms13_bullet_speed_carry`: a .308 through a thin plate and through a body comes out at `v × sqrt(kept / in)`,
  within 0.01.
- All ballistics, creature, range, mech, sentry bot, wildlife and rig tests pass, except `ms13_armor_ratings`
  (pre-existing).
- The rig report's stop/pass pattern behind cover and walls is unchanged: every cell that was 0 still is. Its
  damage numbers move a lot both ways run to run (1–3 shots a cell), so no tuning was drawn from them (Phase 8).

### Phase 6 record (2026-12-03)

**Skull shell.** An organ can name the shell it sits in (`bullet_behind`); the brain sits in the skull. A round
reaches the brain only when the skull is on its path, whole or cracked (a broken skull is no layer, but its coverage
still counts). Organ splash honours the same rule (`bullet_shielded()`), since splash was leaking past the skull: the
brain was hurt in 83% of head hits instead of ~70%. The brain's hit chance went 70 → 82, so that with the skull's 85%
it is still on about 70% of head paths. The skull already sits shallower (`BULLET_DEPTH_MIDDLE`), so a round stopped in
it never reaches the brain.

**Bone disruption.**
- **Deflection.** A bone turns a round aside with chance
  `share ^ MS13_BULLET_BONE_DEFLECT_EXPONENT (4) × get_destabilisation_factor()`. `share` is how much of the round the
  bone soaks anyway; the destabilisation factor (velocity over mass) is how easily the round is thrown off, so heavy
  magnums punch through (user, 2026-12-03). The rest of the round goes into the bone and the wound there, and nothing
  behind it is touched. Measured, with the ribs always on the path and the heart behind them, 300 shots each:

  | Round | Turned aside |
  | :--- | :--- |
  | .22 | 22% |
  | 9mm | 20% |
  | .357 | 4% |
  | .44 | 2% |
  | 5.56 | 2% |
  | .308 | 0.7% |
  | .50 | 0 |

  Spent rounds (slowed by armor or tissue) have a bigger share, so they're turned aside far more often.
- **Destabilisation.** The deformation a bone causes is scaled by `get_destabilisation_factor()` (velocity over mass,
  0.15–1.5). A light, fast round comes out of a bone more mangled and dumps more into what follows; a heavy one
  smashes through nearly intact. With today's ammo the 9mm (mass 1) still out-yaws the 5.56 (mass 3); the Phase 7
  reference weights (5.56 0.8, 9mm 0.85, .308 2.3, .50 11.5) give the spec's order.
- **Fractures.** A round in the flesh breaks only a bone it crosses. DD's chance break from the limb's total damage is
  off while a pointed round is being resolved (`/obj/item/bodypart/receive_damage()` in `bone.dm`). Before, every
  30mm hit set the ribcage to 50 even when the round missed it. A stopped round's blunt blow (no point) can still
  crack ribs that way.

**STR, END, LCK (D3).**
- **STR** only makes muscle and bone denser (`get_strength_density()`, soak and melee natural armor), no longer
  tougher.
- **END** sets max health for every organ, muscle and bone (`update_organ_toughness()`), by the same 5% a point that
  already applies to limbs (`SPECIAL_ENDURANCE_TOUGHNESS`). It runs on stat changes and on any organ's `Insert()`. Not
  the brain, whose damage stages are fixed numbers (`BRAIN_DAMAGE_*`). Thresholds are fractions of max health, so they
  scale with it.
- **LCK** scales the chance a round crosses a vital organ or major vessel (`bullet_vital`: brain, heart, lungs, liver,
  carotid, aorta) by `1 − 0.03 × (LCK − 5)`. Measured heart hits per 400 chest shots: LCK 1: 126, LCK 5: 111, LCK 10: 89.

**Flagged, not done (needs the user's call):**
- **Tissues as Quality × Thickness.** §8 says tissues use the same Quality/Thickness/Integrity stats as armor. They
  already go through the same stopping-power maths as every wall and plate (organ `PUNCTURE` → `ms13_armor_stopping_power()`),
  and soak a share of the round rather than stop it outright. The armor resolver's Quality × mm formula was fit to the
  §5 plate tables, and §8 gives no numbers to fit tissues to. Converting would relabel the same organ ratings and risk
  the calibrated body damage, for nothing a test could measure. Proposed: keep organ ratings as they are.
- ~~Species body depth~~: done at the user's request (2026-12-03), below.

**Body depth.** `/mob/living/var/body_depth` (1 = an average human).
- **People:** every tissue layer's stopping power is scaled by it.
- **Creatures:** it compounds their flesh share like thickness: `1 − (1 − bullet_min_absorb) ^ depth`.
- **Values:** feral ghouls (`/mob/living/basic/ms13/ghoul` and subtypes) are 0.85, wasted, so rounds go through them
  cleaner (a 9mm: 22 → 19.7 damage, still through every time). No human species differs yet; Super Mutants would sit
  above 1.

**Tests:**
- New `ms13_bullet_biology`:
  - A head shot with the skull off the path never hurts the brain.
  - A thinner person and a thinner ghoul each catch less of a .308.
  - Ribs in front of the heart spare it from at least 10 of 200 .22s and at most 3 of 200 .50s (statistical, with a
    wide margin).
  - A 30mm that misses the ribs leaves them whole.
- `ms13_special` now checks that END, not STR, sets muscle max health.
- `ms13_bullet_speed_carry` pins its body's path to muscle, since a rib could now very occasionally keep the .308 in.
- Passing: ballistics, creature and SPECIAL tests (3 runs), medical, organ, nerve, tissue, wound, raider, range and rig
  tests. Exceptions: `ms13_armor_ratings` (pre-existing), and `limb_attach` ("hand not usable after connection"), which
  fails the same way with this phase's `Insert()` hook switched off and touches nothing else here: pre-existing.

### Phase 7 record (2026-12-03)

**Ammo.** Every player round is set to its class's reference round (Phase 1 record). Speeds already matched; weight,
hardness and a few energies didn't.
- `BULLET_HARDNESS(h, tip)` gives a round's own armor for an exact hardness on its tip (`get_own_hardness_ratio()` is
  `tip × sqrt(PUNCTURE / 50)`).
- Loads follow the rifle file's note: standard is soft-pointed, `fmj` and `hv` are a little harder, `ap` is hard.
  `junk` is slower and `hv` faster, and their energy now goes with speed squared, so `junk` carries less and `hv` more.
  Before, the load only changed speed.

| Round | Energy | v | Weight (was) | Hardness std / fmj+hv / ap (was std) |
| :--- | :--- | :--- | :--- | :--- |
| .22 | 25 (30) | 1.11 | 0.25 (1) | 0.7 / 0.85 / 1.4 (1.2) |
| 9mm | 40 | 1.11 | 0.85 (1) | 0.9 / 1.05 / 1.4 (1.2) |
| 10mm | 45 (25) | 1.11 (2.0) | 1.3 (2) | 0.9 / 1.05 / 1.4 (1.1) |
| .45 ACP | 45 (60) | 0.91 | 1.5 (2) | 0.8 / 0.95 / 1.4 (0.88) |
| .357 | 50 | 1.25 | 1.15 (2) | 0.9 / 1.05 / 1.5 (1.2) |
| .44 | 60 | 1.25 | 1.75 (3) | 0.9 / 1.05 / 1.7 (1.63) |
| 12.7mm pistol | 70 (40) | 1.25 (2.0) | 2.2 (3) | 1.0 / 1.15 / 1.7 (1.1) |
| 5.56 | 50 | 2.0 | 0.8 (3) | 1.1 / 1.25 / 1.7 (0.92) |
| 7.62 | 70 | 2.0 | 1.6 (4) | 1.0 / 1.15 / 1.7 (1.1) |
| .308 | 80 | 1.67 | 2.3 (5) | 1.0 / 1.15 / 1.7 (0.92) |
| .45-70 | 80 | 1.43 | 2.0 (4) | 0.9 / 1.05 / 1.7 (1.7) |
| .50 BMG | 150 | 1.67 | 11.5 (8) | 1.2 / 1.4 / 2.2 (1.9) |

- **`junk` / `hv` energies:**
  - .22: 22 / 32
  - 9mm: 36 / 51
  - 10mm: 40 / 57
  - .45: 41 / 54
  - .357: 40 / 65
  - .44: 47 / 78
  - 12.7mm: — / 92
  - 5.56: 26 / 78
  - .308: 59 / 115
  - .45-70: — / 109
  - .50: — / 216
- **Fixes:**
  - 10mm and 12.7mm had no speed and flew at the base 2.0, and their `fmj` loads had stray damage overrides (10mm 30,
    12.7mm 45). 10mm is now a heavier standard pistol and 12.7mm a magnum pistol.
  - 7.62 `fmj` had `damage = 30`, now the standard 70.
  - The .44 takes `WIDTH_45CAL` (1.3), as its reference does.
- **Shotguns** (no §5 class): lead buckshot 0.7 (weights 0.4 / 0.35 junk / 0.25 000), lead slug 0.8 (weight 3), steel
  flechettes 1.7 (weight 0.1).
- **Machine rounds that had the default weight 3:**
  - Sentry bot 5mm: 0.6. Before, it hit armor like a heavy rifle round.
  - Protectron nail: 0.3.
  - Vehicle canister ball: 3, as it was before it picked up buckshot's pellet weight.
- **Defines:** the round-armor defines no longer used (`BUCKSHOT`, `SLUG`, `SOFTPOINT_*`, `FMJ_PISTOL`, `HP_*`,
  `HIGH_CAL_*`, `GIANT_CAL_PISTOL`, `AP_*`) are deleted. `FMJ_RIFLE`, `GIANT_CAL_RIFLE` and `ANTI_MATERIEL` stay for
  sentry rounds, vehicle shells and gauss.
- **Barrier ratings.** Worked out again as the least PUNCTURE that stops each class at the muzzle; they're read by
  creature hides, mechs and vehicle walls. `ARMOR_HANDGUNS` 40 → 55 (10mm hv the hardest), `ARMOR_SHOTGUNS` 45 → 35,
  `ARMOR_RIFLES` 90 → 100, `ARMOR_HEAVY_RIFLES` 120 → 140. `ARMOR_MAGNUMS` 60 and `ARMOR_ANTI_MATERIEL` 250 still hold.
  `ms13_armor_ratings`, failing since before Phase 1, passes again.
- **Rig, fixed at the user's request:** with the reference hardness, the soft .22 and the slow .45 stopped getting
  through a wooden pallet or log wall, and the .44 stopped getting through a brick stack. Those barriers' ratings were
  set against the old, harder pistol rounds; refitting the barriers keeps the rounds on spec:

  | Barrier | PUNCTURE |
  | :--- | :--- |
  | Log wall | 10 → 5 |
  | Fresh log wall | 15 → 6 |
  | Pallet stack | 15 → 6 |
  | Brick stack | 40 → 30 |

  Rig now:
  - **Pallet:** .22 11.6, .45 30.7.
  - **Log wall:** .22 13.7, .45 32.9.
  - **Brick stack:** .44 13.1; 9mm and .45 still stopped.

  Rifles lose a little less in these barriers. Sandbags, concrete, brick and reinforced walls are unchanged.

**Armor profiles (D4, judged).** Every remaining item rated PUNCTURE 15 or more now has a profile:

| Profile | Items |
| :--- | :--- |
| `riot` (composite Medium + backer; arms and legs 60%) | elite riot gear |
| `metal`, `metal/mk2` | Legion veteran; Legion centurion and praetorian; raider plated jacket; pointman coat |
| `leather_mk1` | head paladin battlecoat, Legion prime and scout, tesla armor, Drylander robes, armored black/blue/brown winter jackets, reinforced winter apparel |
| `leather_mk2` | assassin, Legion explorer, speculatore and vexillarius, bounty hunter jacket, captain coat, armored trenchcoat, armored orange winter jacket |
| `kevlar_slim` | raider kevlar jacket |
| NCR vests (user, 2026-12-03: cruddy ones like leather, better ones ballistic fiber) | infantry vest `leather_mk1`, reinforced infantry vest `leather_mk2`, mantle vest `kevlar`, reinforced mantle `kevlar/military` |
| `helmet` (mild steel Low, 60% of the head) | junk, bladed, eyebot, NCR infantry, vault security, tesla, civil defense, Baron's Visage, Legion prime, decanus and veteran, banded and plated hoods |
| `helmet/heavy` (Medium, 85%), `/plated` (High, 90%) | heavy metal, assaultron, snowguard visored, Legion centurion, inquisitor; Legion praetorian |
| `helmet/kevlar` (fiber Medium, 65%), `/light` (Low) | army helmet; Brotherhood kevlar and Brotherhood combat helmets |
| `helmet/combat` (composite Medium, 70%) | combat helmet |
| `helmet/riot` (composite Low, 85%), `/heavy` (Medium) | elite riot helmet; bounty hunter's helmet |
| `helmet/leather` (leather Medium) | Drylander Headtaker hood |

**Left without a profile:**
- **Gloves and boots.** Hands and feet aren't separate hit locations, and DD's `clothingonpart()` never counts gloves
  or boots as covering an arm or leg, so a profile would never be read.
- **The space helmet** (PUNCTURE 15).

**Cloth (user, 2026-12-03: "worse or on par with leather").** Profiles on the base types, so anything without its own
profile inherits one. Coverage is everything, read only on what the garment covers.
- `cloth`: Low-tier leather at quality 2, half leather's. On `under/ms13`, `head/helmet/ms13` (hats), `head/ms13/hood`,
  `head/hooded/ms13`, `head/soft/ms13` and `neck/cloak/ms13`.
- `cloth/heavy`: Low-tier leather at full quality. On `suit/ms13`, `suit/toggle/ms13`, `suit/hooded/ms13` and
  `suit/armor/ms13`: coats, jackets, robes, light armor.
- Neither stops a pistol round. Each takes a little energy and speed out of it, and they stack (a jacket over a
  uniform is two layers). Wear goes onto the garment's own integrity, as with any worn armor.

**Found, not changed:** `armor.dm` declares `TYPEINFO_DEF(/obj/item/clothing/suit/hooded/ms13/reinf/mon_city)`, a
path that doesn't exist. The reinforced winter apparel is `suit/ms13/veteran_coat/reinf/mon_city`, so it gets its
parent's stock armor instead of the PUNCTURE 15 set there. It's a melee and laser armor fix, so it's left for the user.

**Tests:**
- All 17 ballistics tests pass three times.
- Firing range, mech, sentry bot, wildlife, raider, creature, monster, gun and rig tests pass. `ms13_cdda_monsters`'s
  charge-knockdown check failed once in a batch and then passed 3 of 3 alone: timing, not bullets.
- 0 runtimes.
- `ms13_special`'s dense-muscle check now takes off the power armor frame the weakling put on earlier in the test. The
  frame's underlayer was catching the lighter, retuned 7.62 and made the "nothing but muscle" comparison flaky.

### Phase 8 record (2026-12-03, first run)
**How to run.** Unit test `ms13_ballistics_verify` (`ballistic_armor.dm`) fires 50 shots of every round into every §5
material and thickness (the real `resolve()`, with variance, armor reset each shot) and 50 into a bare chest (the real
`penetrating_hit()`). It fails only if a round comes out with more energy than it went in with, and writes
`data/ballistics_verify.json`. `python tools/ballistics_fit/verify.py data/ballistics_verify.json` holds that against
`targets.py`'s 193 §5 cells and the §4 unarmored column; it exits 1 on a wrong stop/penetrate cell. A stop cell may let
1 shot in 4 through and a penetrate cell may lose 1 in 4. In-game rounds are used where they exist; the high-speed
pistol and magnum rifles (D8) use reference stats, and the slowed autocannon is the real 30mm at v 2.
§4's armored columns (quality 0–40) aren't checked separately: §5 states the same outcomes per material.

**Energy:** never grows, on any of ~24,000 armor shots or 950 body shots. Runs 72s; 0 runtimes.

**Wrong outcome: 7 of 193 cells**, all within ~10% of the stop/penetrate line, where the ±12% per-shot variance makes
them coin flips:
- Fiber Low vs .44 (through 42%) and fiber Medium vs .45-70 (through 14%): both accepted by the user (Phase 1 record).
- Composite Low vs .308 (through 26%, limit 25%), composite Very High vs AP .50 (28%), mild Medium vs .44 (70%, wants
  75%+), mild Very High vs AP magnum rifle (38%), mild Extreme vs AP .50 (60%).

**Blow and disruption bands:** 26 armor cells miss their §3 band, mostly by 1–3 points (as the Phase 1 residuals
predicted). The larger ones:
- Ballistic steel Extreme vs a slowed 30mm: always stopped, blow ~54, short of Lethal (72). The real 30mm's hardness
  (`GIANT_CAL_RIFLE`, ~1.9) is under the reference 2.5 (flagged in Phase 1). Extreme composite does land Lethal.
- Fiber Extreme vs .50: through 49 times in 50; §5 says it "may stop" one.
- Fiber Extreme vs magnum rifle blow ~43 (wants 24–36); ballistic steel Extreme vs AP .50 ~37 (14–36); composite
  Extreme vs AP .50 ~44 (24–36).

**Bare chest (§4 unarmored column), before the fix:** the .44 got out only 30% of the time, the 5.56 got out more
often than the .308 (76% vs 70%), and the .50 left 94 of its 150 in one unarmored person.
Root cause: flesh soaked a round by its energy, speed and hardness only, never its weight, and counted width twice
(the width dump plus width in every layer's soak).

**Fix (user, 2026-12-03: ".44 can exit a bit more, 5.56 a little less, the .50 shouldn't be significantly subdued by
a single unarmored person").** Each layer's push now carries a drive term:
`(bullet_mass / width² / MS13_BULLET_TISSUE_DENSITY_REFERENCE / get_destabilisation_factor()) ^ MS13_BULLET_TISSUE_DENSITY_EXPONENT`.
That's weight over frontal area (sectional density), against how readily the round yaws. The exponent is 0.5 and
the reference 0.53, about a 5.56's, so the 5.56 is at par. Width left the per-layer soak; the width dump on entry
stays. Fragments now carry their share of the parent's weight (they kept the default 3).

| Round | Dealt before → after | Gets out before → after | Exit energy after |
| :--- | :--- | :--- | :--- |
| .22 | 25 → 25 | 0 → 0% | — |
| 9mm | 37 → 36 | 12 → 24% | ~14 |
| .45 | 43 → 42 | 6 → 14% | ~18 |
| .44 | 53 → 44 | 30 → 64% | ~23 |
| 5.56 | 33 → 34 | 76 → 68% | ~23 |
| .308 | 54 → 31 | 70 → 100% | ~48 |
| .45-70 | 63 → 44 | 57 → 98% | ~36 |
| .50 | 94 → 36 | 100 → 100% | ~114 |
| 30mm | 121 → 87 | 100 → 100% | ~153 |
Now in §4's bands except the .50 (36, Severe starts at 38), the .45 (exit ~18, wants 8–16) and the test-only magnum
rifles, which pass through with only 19–30 left behind. Fewer bone deflections for heavier rounds follow from the same
term. Armor (§5) is untouched by this.

**Tests after the fix:** the verification test, all 17 ballistics tests, the firing range, the rig and both raider
tests pass. Normal build: 0 errors. 0 runtimes.

### Phase 8, second pass: live fire, cavity and hydrostatic shock (2026-12-03)
A live-fire test (`ms13_ballistics_rig/live`, `ballistics_rig_test.dm`) has real guns fire at dressed people, and it
broke §8's guardrail: a round straight through the brain did 7 (9mm), 5 (.308) and 1 (.50) of the brain's 200, and
bigger rounds did less. Flesh soaks a round by `stopping / (stopping + energy × v × hardness × drive)`, so what a
layer takes levels off at `stopping / (v × hardness × drive)` however much the round carries; a heavy round's drive
makes that smaller still. Energy alone can't separate a rifle head shot from a pistol one either: a pistol stops in
the head and leaves everything there.

The user, 2026-12-03:
- A fat pistol out-damaging an unlucky 5.56 or .308 is fine.
- "The .50 BMG should do more."
- Anything beyond a pistol should do a lot of damage to a head, not hardcoded.
- The heart shouldn't be instantly fatal; that should depend on the damage done.

Two terms, both from §8's own vocabulary:
- **Temporary cavity** replaces the width dump. Of what reaches the body, a share
  `MS13_BULLET_CAVITY × (width² × v² − 1)` (0.053, capped at 0.35) moves with the round and splits evenly over every
  layer it reaches. If a bone stops it, the deflecting layer takes the rest. A 9mm puts ~4% into the cavity, a
  5.56 ~16%, a .50 ~28%.
- **Hydrostatic shock**: an organ on a round's channel is torn by the energy it soaked × its `bullet_brittleness` ×
  v^`MS13_BULLET_SHOCK_EXPONENT` (2), never under 1 for 1.
  - This is §8's "brittleness, not damage multipliers": it costs the round nothing.
  - The brain is 12 (soft, and shut in bone). Muscle (elastic) and bone (its own fracture rules) are 0. Everything
    else is 1.
  - A blow from a stopped round tears 1 for 1.
  - `bullet_shock_damage` keeps the torn-beyond-energy part apart, so the conservation checks still count energy.

Straight through skull and brain, and through ribs and heart (20 shots each):

| Round | Brain (dies at 200) | Heart (of 30) |
| :--- | :--- | :--- |
| .22 | 12 | 1 |
| 9mm | 116 | 2 |
| .45 | 123 | 3 |
| .44 | 160 | 24 |
| 5.56 | 200 | 27 |
| .308 | 200 | 27 |
| .45-70 | 200 | 24 |
| .50 | 200 | 30 |

A brain at 200 dies and kills its owner (`set_organ_dead`). Live fire agrees: rifle head hits that cross the brain
kill. Head hits through the face or a gap in the skull (§8: ~85% skull coverage) don't reach it.

Bare chest after: the .50 deals 47 (was 36, now Severe) and still leaves with ~101; the .308 37; the 5.56 40, with
overpenetration 48% (was 68%). The 30mm is back to Lethal (84). Energy never grows. The same 7–8 borderline armor cells
as the first run (armor code unchanged).
Still outside their bands:
- .44 overpenetration 57–72% across runs (wants 75%+).
- .45 exit ~16.5 (wants 8–16).
- The test-only magnum rifles deal 32–38 (wants 38–52).

Found, not changed:
- A head shot aimed from 7 tiles lands on the head 0–4 times in 10 (DD's zone miss chance).
- Advanced combat armor that stops a .50 lands a 48 blow, which is Severe and in band. Over the next 20 seconds the
  limb's own bone and muscle react to that blow, so the live total roughly doubles. This was there before.
- The live rig's victims shared one airless tile and choked on CO2 after about 40 people; the side chat fixed it
  with `make_air()`.

**Tests:** the verification test, all 17 ballistics tests. 0 runtimes.
