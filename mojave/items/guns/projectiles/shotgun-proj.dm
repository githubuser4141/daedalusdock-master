/obj/projectile/bullet/pellet/ms13
	icon = 'mojave/icons/objects/projectiles/projectiles.dmi'
	icon_state = "buckshot"
	name = "base mojave sun shotgun pellet"
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	embedding = null
	// a single shell fires several of these at once - letting each pellet independently trigger its own
	// fragmentation event would multiply into a huge burst of extra projectiles from one shot
	canFragment = FALSE

//12 gauge
TYPEINFO_DEF(/obj/projectile/bullet/pellet/ms13/buckshot)
	default_armor = BULLET_HARDNESS(0.7, BULLET_TIP_SHARP) // Soft lead.
/obj/projectile/bullet/pellet/ms13/buckshot
	icon_state = "buckshot"
	name = "buckshot pellet"
	damage = 25
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	bullet_mass = 0.4
	bullet_width = WIDTH_30CAL

/obj/projectile/bullet/pellet/ms13/buckshot/junk
	name = "junkshot pellet"
	speed = BULLET_SPEED_BASELINE + (BULLET_SPEED_PISTOL - 0.05)
	damage = 20
	bullet_mass = 0.35

/obj/projectile/bullet/pellet/ms13/buckshot/triple
	name = "000 buckshot pellet"
	damage = 15
	bullet_mass = 0.25
	bullet_width = WIDTH_25CAL

TYPEINFO_DEF(/obj/projectile/bullet/pellet/ms13/flechette)
	default_armor = BULLET_HARDNESS(1.7, BULLET_TIP_SHARP) // Steel darts.
/obj/projectile/bullet/pellet/ms13/flechette
	icon_state = "nail"
	name = "flechette dart"
	damage = 15
	bullet_mass = 0.1
	bullet_width = WIDTH_SUBCALIBER

TYPEINFO_DEF(/obj/projectile/bullet/ms13/slug)
	default_armor = BULLET_HARDNESS(0.8, BULLET_TIP_SHARP) // Soft lead.
/obj/projectile/bullet/ms13/slug
	icon_state = "slug"
	name = "12g slug"
	damage = 80
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_PISTOL
	bullet_mass = 3
	bullet_width = WIDTH_SLUG
