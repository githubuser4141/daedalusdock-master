// Every round is set to its class's reference round (docs/BALLISTICS_SPEC.md, Phase 1 record): energy (damage), speed,
// weight (bullet_mass), width and hardness (BULLET_HARDNESS). The standard load is soft-pointed, fmj a little harder,
// ap hard, junk slower and hv faster; energy goes with speed squared, so junk carries less and hv more.
// Pistol ap is the spec's high-speed pistol: a light, fast steel core, narrower than the case. It gets through
// soft and hard armor better than a .44 for less energy, so less of a blow when it's stopped.

//.45
TYPEINFO_DEF(/obj/projectile/bullet/ms13/c45)
	default_armor = BULLET_HARDNESS(0.8, BULLET_TIP_ROUNDED)
/obj/projectile/bullet/ms13/c45
	name = ".45 bullet"
	icon_state = "merehandgun_bullet"
	damage = 45
	// A big round-nosed slug moving slowly: it hits flesh hard but does little to armor.
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SUBSONIC
	bulletTipType = BULLET_ROUNDED
	bullet_mass = 1.5
	bullet_width = WIDTH_45CAL

/obj/projectile/bullet/ms13/c45/junk
	damage = 41
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SUBSONIC - BULLET_SPEED_SLOWER

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c45/fmj)
	default_armor = BULLET_HARDNESS(0.95, BULLET_TIP_ROUNDED)
/obj/projectile/bullet/ms13/c45/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c45/ap)
	default_armor = BULLET_HARDNESS(1.4, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c45/ap
	bulletTipType = BULLET_SHARP
	damage = 30
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST
	bullet_mass = 0.3
	bullet_width = WIDTH_20CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c45/hv)
	default_armor = BULLET_HARDNESS(0.95, BULLET_TIP_ROUNDED)
/obj/projectile/bullet/ms13/c45/hv
	damage = 54
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SUBSONIC + BULLET_SPEED_PISTOL

//.22
TYPEINFO_DEF(/obj/projectile/bullet/ms13/c22)
	default_armor = BULLET_HARDNESS(0.7, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c22
	name = ".22 bullet"
	icon_state = "merehandgun_bullet"
	damage = 25
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	bullet_mass = 0.25
	bullet_width = WIDTH_20CAL

/obj/projectile/bullet/ms13/c22/junk
	damage = 22
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SLOWER

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c22/fmj)
	default_armor = BULLET_HARDNESS(0.85, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c22/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c22/ap)
	default_armor = BULLET_HARDNESS(1.4, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c22/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c22/hv)
	default_armor = BULLET_HARDNESS(0.85, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c22/hv
	damage = 32
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM

//9mm
TYPEINFO_DEF(/obj/projectile/bullet/ms13/c9mm)
	default_armor = BULLET_HARDNESS(0.9, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c9mm
	name = "9mm bullet"
	icon_state = "merehandgun_bullet"
	damage = 40
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	bullet_mass = 0.85
	bullet_width = WIDTH_35CAL

/obj/projectile/bullet/ms13/c9mm/junk
	damage = 36
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SLOWER

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c9mm/fmj)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c9mm/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c9mm/ap)
	default_armor = BULLET_HARDNESS(1.4, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c9mm/ap
	damage = 30
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST
	bullet_mass = 0.25
	bullet_width = WIDTH_20CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c9mm/hv)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c9mm/hv
	damage = 51
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM

//10mm, a heavier standard pistol round
TYPEINFO_DEF(/obj/projectile/bullet/ms13/c10mm)
	default_armor = BULLET_HARDNESS(0.9, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c10mm
	name = "10mm bullet"
	icon_state = "merehandgun_bullet"
	damage = 45
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	subtractible_armour_penetration = 15
	bullet_mass = 1.3
	bullet_width = WIDTH_40CAL

/obj/projectile/bullet/ms13/c10mm/junk
	damage = 40
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SLOWER
	subtractible_armour_penetration = 5

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c10mm/ap)
	default_armor = BULLET_HARDNESS(1.4, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c10mm/ap
	subtractible_armour_penetration = 30
	damage = 30
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST
	bullet_mass = 0.28
	bullet_width = WIDTH_20CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c10mm/fmj)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c10mm/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c10mm/hv)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c10mm/hv
	damage = 57
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM

//12.7mm, a magnum pistol round
TYPEINFO_DEF(/obj/projectile/bullet/ms13/m12mm)
	default_armor = BULLET_HARDNESS(1, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m12mm
	name = "12.7mm bullet"
	icon_state = "medium_bullet"
	damage = 70
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM
	subtractible_armour_penetration = 35
	bullet_mass = 2.2
	bullet_width = WIDTH_50CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m12mm/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m12mm/ap
	subtractible_armour_penetration = 45

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m12mm/fmj)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m12mm/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m12mm/hv)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m12mm/hv
	damage = 92
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG
