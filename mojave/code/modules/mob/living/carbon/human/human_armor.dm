/**
 * While wearing power armor, BRUTE damage to a zone with an intact component routes entirely to
 * that component instead of the wearer: subarmor absorbs part of the hit, the component's own
 * take_damage() eats the rest (using its own subarmor/integrity), and the wearer takes 0. Once a
 * zone's component is missing or destroyed - or the hit's own armor_penetration meets or exceeds
 * that zone's total subarmor rating for the relevant damage type - it no longer intercepts
 * anything, and that hit skips subarmor entirely (ignore_subarmor = TRUE) rather than
 * half-protecting through a part that was either broken or punched clean through.
 */
/mob/living/carbon/human/apply_damage(damage = 0, damagetype = BRUTE, def_zone = null, blocked = 0, forced = FALSE, spread_damage = FALSE, sharpness = NONE, attack_direction = null, obj/item/attacking_item = null, ignore_subarmor = FALSE, armor_penetration = 0)
	// A bullet's armor was settled by get_bullet_transfer_fraction() (ballistic_armor.dm).
	if(resolving_bullet_hit)
		return ..(damage, damagetype, def_zone, blocked = 0, forced = forced, spread_damage = spread_damage, sharpness = sharpness, attack_direction = attack_direction, attacking_item = attacking_item, ignore_subarmor = TRUE, armor_penetration = armor_penetration)
	blocked += physiology?.damage_resistance // DD's real human apply_damage() did this - see damage_procs.dm
	if(!forced && damagetype == BRUTE && !ignore_subarmor && istype(wear_suit, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor))
		var/obj/item/bodypart/hit_part = isbodypart(def_zone) ? def_zone : get_bodypart(deprecise_zone(def_zone))
		if(hit_part)
			var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/pa = wear_suit
			var/obj/item/ms13/power_armor/PA_part = pa.module_armor[hit_part.body_zone]
			if(PA_part && PA_part.atom_integrity > 0)
				var/subarmor_flag = CRUSHING
				if(sharpness & SHARP_IMPALING)
					subarmor_flag = IMPALING
				else if(sharpness & SHARP_POINTY)
					subarmor_flag = PIERCING
				else if(sharpness & SHARP_EDGED)
					subarmor_flag = CUTTING
				var/zone_subarmor = getsubarmor(hit_part, subarmor_flag) || 0
				// melee weapons carry their own armor_penetration on the item; projectiles have
				// nowhere else to put it since /obj/projectile isn't an /obj/item, so bullet_act()
				// passes theirs through the armor_penetration arg instead - see living_defense.dm.
				var/incoming_ap = max(armor_penetration, attacking_item?.armor_penetration || 0)
				if(incoming_ap < zone_subarmor)
					var/routed_damage = max(damage * 0.2, damage - zone_subarmor)
					// AI EDIT: no damage_flag here on purpose - take_damage() internally re-runs
					// run_atom_subarmor() using PA_part's own subarmor, which is already folded into
					// getsubarmor() above (checksubarmor() adds the part's rating on top of the suit's).
					// Passing subarmor_flag through double-applies the same reduction twice, making the
					// component nearly unbreakable in practice.
					PA_part.take_damage(routed_damage, damagetype)
					return 0
			return ..(damage, damagetype, def_zone, blocked, forced, spread_damage, sharpness, attack_direction, attacking_item, ignore_subarmor = TRUE, armor_penetration = armor_penetration)
	return ..()

/mob/living/carbon/human/wearing_power_armor()
	return istype(wear_suit, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor)

/mob/living/carbon/human/getsubarmor(def_zone, d_type)
	if(!def_zone)
		//no averaging values when no bodypart is specified, that's stupid
		return 0
	if(isbodypart(def_zone))
		return checksubarmor(def_zone, d_type)
	var/obj/item/bodypart/affecting = get_bodypart(deprecise_zone(def_zone))
	if(affecting)
		//If a specific bodypart is targeted, check how that bodypart is protected and return the value.
		return checksubarmor(affecting, d_type)

//We only get the best edge protection, no stacking
/mob/living/carbon/human/get_edge_protection(def_zone)
	var/obj/item/bodypart/affecting
	if(def_zone)
		if(isbodypart(def_zone))
			affecting = def_zone
		else
			affecting = get_bodypart(deprecise_zone(def_zone))

	//No support for averaging out edge protection because it'd be fucking stupid
	if(!affecting)
		return 0

	var/edge_protection = 0
	var/list/clothings = clothingonpart(affecting)
	for(var/obj/item/clothing in clothings)
		edge_protection = max(edge_protection, clothing.subarmor.getRating(EDGE_PROTECTION))
	return max(edge_protection, physiology.subarmor.getRating(EDGE_PROTECTION))

//We only get the most superficial armor flags, no stacking!
/mob/living/carbon/human/get_subarmor_flags(def_zone)
	var/obj/item/bodypart/affecting
	if(def_zone)
		if(isbodypart(def_zone))
			affecting = def_zone
		else
			affecting = get_bodypart(deprecise_zone(def_zone))

	//if you don't specify a bodypart then only your physiology matters
	if(!affecting)
		return physiology.subarmor.subarmor_flags

	var/list/clothings = clothingonpart(affecting)
	for(var/obj/item/clothing as anything in clothings)
		return clothing.subarmor.getRating(SUBARMOR_FLAGS)
	return physiology.subarmor.getRating(SUBARMOR_FLAGS)

/mob/living/carbon/human/proc/getallsubarmor(d_type)
	if(!d_type)
		return 0

	var/static/list/converstion_table = list(BLUNT, PUNCTURE)
	if(d_type in converstion_table)
		d_type = CRUSHING
		stack_trace("Called checksubarmor with invalid d_type ([d_type])!")

	var/protection = 0
	for(var/X in bodyparts)
		var/obj/item/bodypart/BP = X
		protection += checksubarmor(BP, d_type)

	return protection

/mob/living/carbon/human/get_subarmor_dt_reduction(def_zone, sharpness = NONE)
	var/subarmor_flag = CRUSHING
	if(sharpness & SHARP_IMPALING)
		subarmor_flag = IMPALING
	else if(sharpness & SHARP_POINTY)
		subarmor_flag = PIERCING
	else if(sharpness & SHARP_EDGED)
		subarmor_flag = CUTTING
	return getsubarmor(def_zone, subarmor_flag)

/mob/living/carbon/human/proc/checksubarmor(obj/item/bodypart/def_zone, d_type)
	if(!d_type)
		return 0

	//for the love of god this should never happen, if it did happen you fucked up
	var/static/list/converstion_table = list(BLUNT, PUNCTURE)
	if(d_type in converstion_table)
		d_type = CRUSHING
		stack_trace("Called checksubarmor with invalid d_type ([d_type])!")

	var/obj/item/bodypart/affecting
	if(def_zone)
		if(isbodypart(def_zone))
			affecting = def_zone
		else
			affecting = get_bodypart(deprecise_zone(def_zone))

	if(!affecting)
		return physiology.subarmor.getRating(d_type)

	var/protection = 0
	var/list/clothings = clothingonpart(affecting)
	for(var/obj/item/clothing as anything in clothings)
		if(istype(clothing, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor))
			var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/pa = clothing
			var/obj/item/ms13/power_armor/PA_part = pa.module_armor[affecting.body_zone]
			if(PA_part && PA_part.atom_integrity > 0)
				protection += PA_part.subarmor.getRating(d_type)
		protection += clothing.subarmor.getRating(d_type)
	protection += physiology.subarmor.getRating(d_type)
	return protection

/mob/living/carbon/human/damage_armor(damage = 0, damage_flag = BLUNT, damage_type = BRUTE, sharpness = NONE, def_zone = BODY_ZONE_CHEST)
	//We need to convert attack flags into actually useful subarmor variables
	var/static/list/conversion_table = list(BLUNT, PUNCTURE)
	if(damage_flag in conversion_table)
		damage_flag = CRUSHING
		if(sharpness & SHARP_IMPALING)
			damage_flag = IMPALING
		else if(sharpness & SHARP_POINTY)
			damage_flag = PIERCING
		else if(sharpness & SHARP_EDGED)
			damage_flag = CUTTING

	if(wear_suit && istype(wear_suit, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor))
		return wear_suit.take_damage(damage, damage_type, damage_flag, 0, def_zone = def_zone)

	var/obj/item/bodypart/affecting
	if(def_zone)
		if(isbodypart(def_zone))
			affecting = def_zone
		else
			affecting = get_bodypart(deprecise_zone(def_zone))

	if(!affecting)
		return damage

	var/list/clothings = clothingonpart(affecting)
	for(var/obj/item/clothing/clothing as anything in clothings)
		if(clothing.take_damage_zone(def_zone, damage, damage_flag, damage_type, sharpness, 100))
			return damage

	return damage
