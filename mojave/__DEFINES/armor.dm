/// The subtractible armor system will never subtract enough damage to go below this percentage of the original damage
#define MAXIMUM_ARMOR_REDUCTION 0.2

// ~armor flags
/// The armor is flexible, and suffers mild blunt damage even if no damage penetrates
#define SUBARMOR_FLEXIBLE (1<<0)

// Armor class defines

#define CLASS1_CRUSH 10
#define CLASS2_CRUSH 25
#define CLASS3_CRUSH 40
#define CLASS4_CRUSH 50
#define CLASS5_CRUSH 65

#define CLASS1_CUT 10
#define CLASS2_CUT 25
#define CLASS3_CUT 40
#define CLASS4_CUT 50
#define CLASS5_CUT 65

#define CLASS1_STAB 10
#define CLASS2_STAB 25
#define CLASS3_STAB 40
#define CLASS4_STAB 50
#define CLASS5_STAB 65

#define CLASS1_PIERCE 10 //Pierce will mostly just be used for bullets for now
#define CLASS2_PIERCE 20
#define CLASS3_PIERCE 40
#define CLASS4_PIERCE 60
#define CLASS5_PIERCE 75

#define CLASS1_LASER 10
#define CLASS2_LASER 25
#define CLASS3_LASER 40
#define CLASS4_LASER 50
#define CLASS5_LASER 60

#define CLASS1_PLASMA 15
#define CLASS2_PLASMA 25
#define CLASS3_PLASMA 45
#define CLASS4_PLASMA 50

#define CLASS1_FIRE 10
#define CLASS2_FIRE 25
#define CLASS3_FIRE 40
#define CLASS4_FIRE 50
#define CLASS5_FIRE 65

#define CLASS1_EDGE 10
#define CLASS2_EDGE 15
#define CLASS3_EDGE 25
#define CLASS4_EDGE 35

// Standardized default_armor tier defines.
// Humans apply BOTH subarmor (flat DT, floor 20%) AND default_armor (% DR after bullet AP):
//   effective_dmg = max(dmg * 0.2, dmg - subarmor_dt) * (100 - max(0, PUNCTURE - AP)) / 100
// Reference vs basic combat armor (MS13_ARMOR_COMBAT + MS13_SUBARMOR_COMBAT: PUNCTURE 50, PIERCING 20):
//   9mm (30 dmg) -> 5.0 | 5.56 (50 dmg) -> 15.0 | .308 (80 dmg) -> 30.0
#define MS13_ARMOR_NONE          list(BLUNT = 0,  PUNCTURE = 0,  SLASH = 0,  LASER = 0,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 0,   ACID = 0)
#define MS13_ARMOR_CLOTH         list(BLUNT = 5,  PUNCTURE = 0,  SLASH = 5,  LASER = 0,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 5,   ACID = 0)
#define MS13_ARMOR_UNIFORM       list(BLUNT = 5,  PUNCTURE = 5,  SLASH = 10, LASER = 5,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 10,  ACID = 5)
#define MS13_ARMOR_LIGHT         list(BLUNT = 20, PUNCTURE = 10, SLASH = 20, LASER = 15, ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 35,  ACID = 15)
#define MS13_ARMOR_LEATHER       list(BLUNT = 35, PUNCTURE = 15, SLASH = 35, LASER = 30, ENERGY = 0,  BOMB = 5,  BIO = 0,  FIRE = 40,  ACID = 30)
#define MS13_ARMOR_LEATHER_REINF list(BLUNT = 50, PUNCTURE = 25, SLASH = 50, LASER = 40, ENERGY = 0,  BOMB = 15, BIO = 0,  FIRE = 60,  ACID = 45)
#define MS13_ARMOR_METAL         list(BLUNT = 50, PUNCTURE = 25, SLASH = 65, LASER = 0,  ENERGY = 15, BOMB = 15, BIO = 0,  FIRE = 55,  ACID = 40)
#define MS13_ARMOR_METAL_REINF   list(BLUNT = 65, PUNCTURE = 40, SLASH = 75, LASER = 15, ENERGY = 20, BOMB = 25, BIO = 0,  FIRE = 60,  ACID = 50)
#define MS13_ARMOR_METAL_HEAVY   list(BLUNT = 75, PUNCTURE = 50, SLASH = 85, LASER = 25, ENERGY = 25, BOMB = 35, BIO = 0,  FIRE = 75,  ACID = 65)
#define MS13_ARMOR_VEST_MIL      list(BLUNT = 45, PUNCTURE = 35, SLASH = 45, LASER = 40, ENERGY = 0,  BOMB = 15, BIO = 0,  FIRE = 50,  ACID = 45)
#define MS13_ARMOR_COMBAT        list(BLUNT = 50, PUNCTURE = 50, SLASH = 50, LASER = 50, ENERGY = 15, BOMB = 25, BIO = 0,  FIRE = 60,  ACID = 50)
#define MS13_ARMOR_COMBAT_ADV    list(BLUNT = 60, PUNCTURE = 85, SLASH = 70, LASER = 60, ENERGY = 25, BOMB = 45, BIO = 0,  FIRE = 75,  ACID = 65)
#define MS13_ARMOR_RIOT          list(BLUNT = 70, PUNCTURE = 45, SLASH = 70, LASER = 50, ENERGY = 20, BOMB = 30, BIO = 0,  FIRE = 75,  ACID = 70)
#define MS13_ARMOR_TESLA         list(BLUNT = 40, PUNCTURE = 15, SLASH = 35, LASER = 80, ENERGY = 80, BOMB = 10, BIO = 0,  FIRE = 60,  ACID = 60)
#define MS13_ARMOR_HAZMAT        list(BLUNT = 15, PUNCTURE = 5,  SLASH = 15, LASER = 20, ENERGY = 20, BOMB = 5,  BIO = 90, FIRE = 70,  ACID = 70)
#define MS13_ARMOR_FIRESUIT      list(BLUNT = 25, PUNCTURE = 5,  SLASH = 30, LASER = 50, ENERGY = 25, BOMB = 25, BIO = 0,  FIRE = 100, ACID = 80)

// Slot-specific accessory / limb-gear defines (kept light on head/torso-overlapping slots to avoid over-stacking).
#define MS13_ARMOR_BOOTS_LIGHT   list(BLUNT = 10, PUNCTURE = 5,  SLASH = 15, LASER = 5,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 15,  ACID = 10)
#define MS13_ARMOR_BOOTS_MIL     list(BLUNT = 20, PUNCTURE = 15, SLASH = 25, LASER = 10, ENERGY = 0,  BOMB = 5,  BIO = 0,  FIRE = 25,  ACID = 20)
#define MS13_ARMOR_BOOTS_HEAVY   list(BLUNT = 30, PUNCTURE = 20, SLASH = 35, LASER = 15, ENERGY = 5,  BOMB = 10, BIO = 0,  FIRE = 35,  ACID = 25)
#define MS13_ARMOR_GLOVES_LIGHT  list(BLUNT = 10, PUNCTURE = 5,  SLASH = 15, LASER = 5,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 15,  ACID = 10)
#define MS13_ARMOR_GLOVES_MIL    list(BLUNT = 15, PUNCTURE = 10, SLASH = 20, LASER = 10, ENERGY = 0,  BOMB = 5,  BIO = 0,  FIRE = 25,  ACID = 15)
#define MS13_ARMOR_GLOVES_HEAVY  list(BLUNT = 25, PUNCTURE = 20, SLASH = 30, LASER = 15, ENERGY = 5,  BOMB = 10, BIO = 0,  FIRE = 35,  ACID = 25)
#define MS13_ARMOR_GOGGLES       list(BLUNT = 5,  PUNCTURE = 0,  SLASH = 5,  LASER = 5,  ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 10,  ACID = 5)
#define MS13_ARMOR_GOGGLES_METAL list(BLUNT = 10, PUNCTURE = 5,  SLASH = 10, LASER = 15, ENERGY = 0,  BOMB = 0,  BIO = 0,  FIRE = 25,  ACID = 15)
#define MS13_ARMOR_GASMASK       list(BLUNT = 5,  PUNCTURE = 5,  SLASH = 10, LASER = 5,  ENERGY = 0,  BOMB = 5,  BIO = 50, FIRE = 20,  ACID = 25)

// Standardized subarmor (flat DT) tier defines matching the default_armor tiers above.
#define MS13_SUBARMOR_LIGHT      list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = 0,           CRUSHING = CLASS1_CRUSH, CUTTING = CLASS1_CUT, PIERCING = 0,             IMPALING = CLASS1_STAB, LASER = CLASS1_LASER, ENERGY = 0,             FIRE = CLASS1_FIRE)
#define MS13_SUBARMOR_LEATHER    list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = 0,           CRUSHING = CLASS2_CRUSH, CUTTING = CLASS2_CUT, PIERCING = CLASS1_PIERCE, IMPALING = CLASS1_STAB, LASER = CLASS2_LASER, ENERGY = 0,             FIRE = CLASS2_FIRE)
#define MS13_SUBARMOR_METAL      list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = CLASS1_EDGE, CRUSHING = CLASS1_CRUSH, CUTTING = CLASS3_CUT, PIERCING = CLASS2_PIERCE, IMPALING = CLASS3_STAB, LASER = 0,            ENERGY = CLASS1_PLASMA, FIRE = CLASS3_FIRE)
#define MS13_SUBARMOR_COMBAT     list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = CLASS2_EDGE, CRUSHING = CLASS2_CRUSH, CUTTING = CLASS3_CUT, PIERCING = CLASS2_PIERCE, IMPALING = CLASS3_STAB, LASER = CLASS2_LASER, ENERGY = CLASS2_PLASMA, FIRE = CLASS3_FIRE)
#define MS13_SUBARMOR_COMBAT_ADV list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = CLASS2_EDGE, CRUSHING = CLASS3_CRUSH, CUTTING = CLASS4_CUT, PIERCING = CLASS3_PIERCE, IMPALING = CLASS3_STAB, LASER = CLASS3_LASER, ENERGY = CLASS3_PLASMA, FIRE = CLASS3_FIRE)
#define MS13_SUBARMOR_RIOT       list(SUBARMOR_FLAGS = NONE, EDGE_PROTECTION = CLASS2_EDGE, CRUSHING = CLASS4_CRUSH, CUTTING = CLASS4_CUT, PIERCING = CLASS2_PIERCE, IMPALING = CLASS3_STAB, LASER = CLASS2_LASER, ENERGY = CLASS2_PLASMA, FIRE = CLASS3_FIRE)

// Ballistic armor (docs/BALLISTICS_SPEC.md, ballistic_armor.dm). Coverage zones, rolled after the hit location.
#define BA_UPPER_TORSO_FRONT "upper_torso_front"
#define BA_UPPER_TORSO_BACK "upper_torso_back"
#define BA_UPPER_TORSO_SIDES "upper_torso_sides"
#define BA_LOWER_TORSO_FRONT "lower_torso_front"
#define BA_LOWER_TORSO_BACK "lower_torso_back"
#define BA_LOWER_TORSO_SIDES "lower_torso_sides"
#define BA_ARMS "arms"
#define BA_LEGS "legs"
#define BA_HEAD "head"
// Aliases, expanded by expand_ballistic_zones().
#define BA_UPPER_TORSO "upper_torso"
#define BA_LOWER_TORSO "lower_torso"
#define BA_BACK_TORSO "back_torso"
#define BA_SIDES "sides"
#define BA_ENTIRE_TORSO "entire_torso"
/// Torso, arms and legs. Heads are left to helmets.
#define BA_ENTIRE_BODY "entire_body"

#define BA_THICKNESS_LOW 1
#define BA_THICKNESS_MEDIUM 2
#define BA_THICKNESS_HIGH 3
#define BA_THICKNESS_VERY_HIGH 4
#define BA_THICKNESS_EXTREME 5

/// Sits right behind its plate and only where the plate is.
#define BA_SUBARMOR_BACKER "backer"
/// A whole armor under the outer one, with its own coverage.
#define BA_SUBARMOR_UNDERLAYER "underlayer"

/// Keeps round power and armor resistance in readable numbers (a 9mm is ~90, a .50 BMG ~630).
#define MS13_BALLISTIC_POWER_SCALE 100
/// Penetration grows slower than kinetic energy does.
#define MS13_BALLISTIC_ENERGY_EXPONENT 0.6
/// Spread of a round's power from shot to shot, as a share of it.
#define MS13_BALLISTIC_VARIANCE 0.12
/// Share of its resistance armor keeps at 0 integrity.
#define MS13_BALLISTIC_BROKEN_RESISTANCE 0.25
/// Kinetic energy (bullet_mass x velocity squared) from which power armor can't ground a stopped round's blow.
#define MS13_BALLISTIC_VEHICLE_KE 60
/// Kinetic energy from which a hit ignores a material's per-hit integrity cap.
#define MS13_BALLISTIC_ANTI_MATERIEL_KE 20
/// A round from within this many degrees of where someone faces hits their front; this close to behind, their back.
#define MS13_BALLISTIC_FRONT_ARC 60
/// Chance a torso hit lands on the lower torso when aimed there, and when aimed anywhere else.
#define MS13_BALLISTIC_LOWER_TORSO_AIMED 75
#define MS13_BALLISTIC_LOWER_TORSO_STRAY 25
/// Share of a stopped round's blow that reaches an organ behind armor that doesn't guard the vitals there.
#define MS13_BALLISTIC_VITAL_BLUNT_SHARE 0.5
