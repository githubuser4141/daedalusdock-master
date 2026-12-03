// Set to the reference rounds; see pistol-proj.dm.

//7.62, between the 5.56 and the .308
TYPEINFO_DEF(/obj/projectile/bullet/ms13/a762)
	default_armor = BULLET_HARDNESS(1, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a762
	name = "7.62 bullet"
	icon_state = "bigroilfe_bullet"
	damage = 70
	// A shorter case than the .308's: slower.
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG
	bullet_mass = 1.6
	bullet_width = WIDTH_30CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a762/junk)
	default_armor = BULLET_HARDNESS(0.85, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a762/junk
	damage = 54
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_MAGNUM

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a762/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a762/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a762/fmj)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a762/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a762/hv)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a762/hv
	damage = 95
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE

#warn standard: ap is more armored, junk is slower, hv is faster fmj, standard is softpoint, fmj is fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a308)
	default_armor = BULLET_HARDNESS(1, BULLET_TIP_SHARP)

//.308
/obj/projectile/bullet/ms13/a308
	name = ".308 bullet"
	icon_state = "bigroilfe_bullet"
	damage = 80
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE
	bullet_mass = 2.3
	bullet_width = WIDTH_30CAL

/obj/projectile/bullet/ms13/a308/junk
	damage = 59
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a308/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a308/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a308/fmj)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a308/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a308/hv)
	default_armor = BULLET_HARDNESS(1.15, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a308/hv
	damage = 115
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST

//5.56

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a556)
	default_armor = BULLET_HARDNESS(1.1, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a556
	name = "5.56 bullet"
	icon_state = "medium_bullet"
	damage = 50
	bulletTipType = BULLET_SHARP
	bullet_mass = 0.8
	bullet_width = WIDTH_20CAL

	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST

/obj/projectile/bullet/ms13/a556/junk
	damage = 26
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_SMG

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a556/ap)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a556/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a556/fmj)
	default_armor = BULLET_HARDNESS(1.25, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a556/fmj

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a556/hv)
	default_armor = BULLET_HARDNESS(1.25, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a556/hv
	damage = 78
	speed =  BULLET_SPEED_BASELINE + BULLET_SPEED_INSANE

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a50MG)
	default_armor = BULLET_HARDNESS(1.2, BULLET_TIP_SHARP)

//50 BMG
/obj/projectile/bullet/ms13/a50MG
	name = ".50 BMG bullet"
	icon_state = "lightfifty_bullet"
	damage = 150
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE
	bulletTipType = BULLET_SHARP
	bullet_mass = 11.5
	bullet_width = WIDTH_50CAL

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a50MG/ap)
	default_armor = BULLET_HARDNESS(2.2, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a50MG/ap

TYPEINFO_DEF(/obj/projectile/bullet/ms13/a50MG/hv)
	default_armor = BULLET_HARDNESS(1.4, BULLET_TIP_SHARP)

/obj/projectile/bullet/ms13/a50MG/hv
	damage = 216
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RIFLE_VFAST

TYPEINFO_DEF(/obj/projectile/bullet/ms13/gauss)
	default_armor = ANTI_MATERIEL

//2mmEC
/obj/projectile/bullet/ms13/gauss
	icon_state = "gauss"
	damage = 200
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_RAILGUN
	bulletTipType = BULLET_ULTRASHARP
	// physically a tiny 2mm flechette despite the damage - mass is about size, not power
	bullet_mass = 1
	bullet_width = WIDTH_SUBCALIBER
