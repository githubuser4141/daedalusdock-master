// Set to the reference rounds; see pistol-proj.dm.

//.44
TYPEINFO_DEF(/obj/projectile/bullet/ms13/m44)
	default_armor = BULLET_HARDNESS(0.9, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m44
	name = ".44 bullet"
	icon_state = "medium_bullet"
	damage = MAGNUM_DAMAGE
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM
	bullet_mass = 1.75
	bullet_width = WIDTH_45CAL

/obj/projectile/bullet/ms13/m44/junk
	damage = 47
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m44/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m44/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m44/fmj)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m44/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/m44/hv)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/m44/hv
	damage = 78
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG

//45-70
TYPEINFO_DEF(/obj/projectile/bullet/ms13/c4570)
	default_armor = BULLET_HARDNESS(0.9, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c4570
	name = ".45-70 bullet"
	icon_state = "medium_bullet"
	damage = BIG_RIFLE_DAMAGE
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG
	bullet_mass = 2
	bullet_width = WIDTH_45CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c4570/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c4570/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c4570/fmj)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c4570/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/c4570/hv)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/c4570/hv
	damage = 109
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE

//.357
TYPEINFO_DEF(/obj/projectile/bullet/ms13/a357)
	default_armor = BULLET_HARDNESS(0.9, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/a357
	name = ".357 bullet"
	icon_state = "medium_bullet"
	damage = MAGNUM_DAMAGE - 10
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM
	bullet_mass = 1.15
	bullet_width = WIDTH_35CAL

/obj/projectile/bullet/ms13/a357/junk
	damage = 40
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a357/ap)
	default_armor = BULLET_HARDNESS(1.5, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/a357/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a357/fmj)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/a357/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a357/hv)
	default_armor = BULLET_HARDNESS(1.05, BULLET_TIP_SHARP)
/obj/projectile/bullet/ms13/a357/hv
	damage = 65
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG
