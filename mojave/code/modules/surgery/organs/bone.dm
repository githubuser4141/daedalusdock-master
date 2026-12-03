// One damageable /obj/item/organ/bone per arm/leg, alongside vessel and muscle. Stability (get_stability(),
// 0-100) multiplies muscle performance (get_muscle_performance(), muscle_movement.dm) rather than adding to
// it - a limb needs a structural baseline before muscle strength matters at all.
// Organ sprites are ported from CEV-Eris (icons/obj/surgery.dmi, AGPL-3.0) into
// mojave/icons/objects/organs/tissue_organs.dmi.

TYPEINFO_DEF(/obj/item/organ/bone)
	default_armor = list(BLUNT = 15, PUNCTURE = 38, SLASH = 50, LASER = 50, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 25, ACID = 25)

/obj/item/organ/bone
	name = "bone"
	desc = "Load-bearing skeletal structure. Best left where it is."
	icon = 'mojave/icons/objects/organs/tissue_organs.dmi'
	icon_state = "ribcage"
	w_class = WEIGHT_CLASS_SMALL
	organ_flags = NONE
	ms13_tissue = TRUE
	maxHealth = MS13_BONE_MAX_HEALTH
	relative_size = MS13_BONE_RELATIVE_SIZE
	external_damage_modifier = MS13_BONE_EXTERNAL_DAMAGE_MODIFIER
	low_threshold_passed = span_info("A dull, deep ache settles into the bone...")
	high_threshold_passed = span_warning("The bone throbs, close to giving out.")
	now_failing = span_userdanger("Something snaps!")
	now_fixed = span_info("The bone finally stops aching.")
	high_threshold_cleared = span_info("The bone stops throbbing.")
	/// Set while DD's break_bones()/heal_bones() bridge is syncing this organ to the limb's own bone state,
	/// so that synthetic damage jump isn't mistaken for a real hit. See applyOrganDamage() below.
	var/bridging_break = FALSE
	bullet_hit_chance = 35
	bullet_depth = BULLET_DEPTH_MIDDLE
	// Breaks by its own fracture rules, not by a cavity.
	bullet_brittleness = 0

/obj/item/organ/bone/l_arm
	name = "left arm bone"
	zone = BODY_ZONE_L_ARM
	slot = ORGAN_SLOT_BONE_L_ARM
	icon_state = "left_arm"
	relative_size = 40

/obj/item/organ/bone/r_arm
	name = "right arm bone"
	zone = BODY_ZONE_R_ARM
	slot = ORGAN_SLOT_BONE_R_ARM
	icon_state = "right_arm"
	relative_size = 40

/obj/item/organ/bone/l_leg
	name = "left leg bone"
	zone = BODY_ZONE_L_LEG
	slot = ORGAN_SLOT_BONE_L_LEG
	icon_state = "left_leg"
	relative_size = 40

/obj/item/organ/bone/r_leg
	name = "right leg bone"
	zone = BODY_ZONE_R_LEG
	slot = ORGAN_SLOT_BONE_R_LEG
	icon_state = "right_leg"
	relative_size = 40

TYPEINFO_DEF(/obj/item/organ/bone/chest)
	default_armor = list(BLUNT = 15, PUNCTURE = 38, SLASH = 50, LASER = 50, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 25, ACID = 25)

/obj/item/organ/bone/chest
	name = "ribcage"
	desc = "Ribs and spine. Protects the organs behind them. Best left where it is."
	zone = BODY_ZONE_CHEST
	slot = ORGAN_SLOT_BONE_CHEST
	icon_state = "ribcage"
	relative_size = 35
	// Gaps between the ribs.
	bullet_hit_chance = 35

TYPEINFO_DEF(/obj/item/organ/bone/head)
	default_armor = list(BLUNT = 15, PUNCTURE = 17, SLASH = 50, LASER = 50, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 25, ACID = 25)

/obj/item/organ/bone/head
	name = "skull"
	desc = "Protects the brain. Best left where it is."
	zone = BODY_ZONE_HEAD
	slot = ORGAN_SLOT_BONE_HEAD
	icon_state = "skull"
	external_damage_modifier = MS13_BONE_SKULL_EXTERNAL_DAMAGE_MODIFIER
	relative_size = 100
	// Around nearly everything in the head.
	bullet_hit_chance = 85

/// 0-100, own damage ratio. Always 0 once destroyed (broken).
/obj/item/organ/bone/proc/get_stability()
	if(organ_flags & ORGAN_DEAD)
		return 0
	return round(100 * (1 - damage / maxHealth), 0.1)

/obj/item/bodypart/proc/get_bone_organ()
	return locate(/obj/item/organ/bone) in contained_organs

/// Bodypart-level lookup, same pattern as get_muscle_performance() (muscle_movement.dm) - 100 (no-op) if this
/// limb has no bone organ installed.
/obj/item/bodypart/proc/get_bone_stability()
	var/obj/item/organ/bone/B = get_bone_organ()
	if(!B)
		return 100
	return B.get_stability()

/// Multiplies the liver's real blood regen (owner.adjustBloodVolumeUpTo() in liver.dm's on_life()) - 1 by
/// default for anyone without bones.
/mob/living/carbon/proc/get_blood_regen_multiplier()
	return 1

/// Averaged across bone-bearing limbs - broken bones are systemic (marrow), not one limb tanking the whole
/// body's regen.
/mob/living/carbon/human/get_blood_regen_multiplier()
	var/total = 0
	var/count = 0
	for(var/obj/item/bodypart/BP as anything in bodyparts)
		var/obj/item/organ/bone/B = BP.get_bone_organ()
		if(!B)
			continue
		total += B.get_stability()
		count++
	if(!count)
		return 1
	return (total / count) / 100

/// What a hit puts into the bone past what it can take splinters out into whatever else shares the limb. A bone
/// that can take the hit just takes it, so nothing is added. bridging_break is set while DD's own break_bones()
/// drives this organ to full damage (apply_bone_break(), injuries.dm), which isn't a hit at all.
/obj/item/organ/bone/applyOrganDamage(damage_amount, maximum = maxHealth, silent, updating_health = TRUE, cause_of_death = "Organ failure")
	. = ..()
	if(damage_amount > 0 && !bridging_break)
		splinter(damage_amount - max(., 0))
	if(ownerlimb)
		ownerlimb.refresh_muscle_effects()

/obj/item/organ/bone/proc/splinter(amount)
	if(amount <= 0 || !ownerlimb)
		return
	var/list/neighbors = list()
	for(var/obj/item/organ/O in ownerlimb.contained_organs)
		if(O != src && !O.cosmetic_only)
			neighbors += O
	if(!length(neighbors))
		return
	var/count = min(MS13_BONE_FRAGMENT_MAX_COUNT, ceil(amount / MS13_BONE_FRAGMENT_DAMAGE))
	for(var/i in 1 to count)
		var/obj/item/organ/victim = pick(neighbors)
		victim.tear(amount / count)
		ms13_medical_debug(owner, "Bone splinter hit [victim.name] for [round(amount / count, 0.1)]")

/**
 * A break is self-contained - local blood loss only (see apply_organ_bleed(), vessel_local_blood.dm), not a
 * life-threatening open bleed. Also stops propping up local blood regen and muscle performance (see
 * get_bone_stability()/get_muscle_performance() callers) until it's healed.
 *
 * Also bridges to DD's own real break_bones()/heal_bones() (bodypart_flags & BP_BROKEN_BONES,
 * code/modules/surgery/bodyparts/injuries.dm) - the reverse bridge is apply_bone_break()/apply_bone_heal()
 * below. Without this, this organ's stability and DD's own limp/splint/interaction-speed break state could
 * silently disagree. NOTE: two independently-tuned break systems now trigger each other - worth revisiting
 * if breaks end up feeling too frequent/rare or double up oddly.
 */
/obj/item/organ/bone/set_organ_dead(failing, cause_of_death)
	. = ..()
	if(!.)
		return
	if(failing && ownerlimb)
		ownerlimb.apply_organ_bleed(MS13_BONE_BREAK_LOCAL_BLEED)
		if(owner)
			to_chat(owner, span_userdanger("Something snaps in your [ownerlimb.plaintext_zone]!"))
		ownerlimb.break_bones(painful = FALSE) // painful=FALSE: applyOrganDamage() already applied pain for this hit
	else if(ownerlimb)
		ownerlimb.heal_bones()
	if(ownerlimb)
		ownerlimb.refresh_muscle_effects()

// apply_bone_break()/apply_bone_heal() bridge lives directly in code/modules/surgery/bodyparts/injuries.dm
// (the real proc bodies) - NOT redeclared here. Those are declared straight on /obj/item/bodypart with
// SHOULD_CALL_PARENT, so a second /obj/item/bodypart/apply_bone_break() in this file would silently replace
// the original body outright instead of layering (same DM redeclaration trap noted elsewhere this session).

/// A round in the flesh breaks the bone only by crossing it (bullet_penetration.dm), not again by DD's chance break
/// from the limb's damage. A stopped round's blunt blow (no point to it) still can.
/obj/item/bodypart/receive_damage(brute = 0, burn = 0, blocked = 0, updating_health = TRUE, required_status = null, sharpness = NONE, modifiers = DEFAULT_DAMAGE_FLAGS, obj/item/weapon_used = null)
	if(owner?.resolving_bullet_hit && sharpness)
		modifiers &= ~DAMAGE_CAN_FRACTURE
	// With its bone and muscle both destroyed, nothing holds the limb on: the next real blow takes it off.
	var/obj/item/organ/bone/B = get_bone_organ()
	var/obj/item/organ/muscle/M = locate() in contained_organs
	var/mangled = brute >= DROPLIMB_MINIMUM_DAMAGE && B && M && (B.organ_flags & M.organ_flags & ORGAN_DEAD)
	. = ..(brute, burn, blocked, updating_health, required_status, sharpness, modifiers, weapon_used)
	// Next tick, so a round still working through the limb doesn't lose it mid-hit.
	if(mangled && owner)
		addtimer(CALLBACK(src, PROC_REF(dismember), (sharpness & SHARP_EDGED) ? DROPLIMB_EDGE : DROPLIMB_BLUNT), 0)

/obj/item/organ/bone/Insert(mob/living/carbon/reciever, special = FALSE, drop_if_replaced = TRUE)
	. = ..()
	if(ownerlimb)
		ownerlimb.refresh_muscle_effects()

/obj/item/organ/bone/Remove(mob/living/carbon/organ_owner, special = FALSE)
	var/obj/item/bodypart/limb = ownerlimb
	. = ..()
	if(limb)
		limb.refresh_muscle_effects()

/// Dragging someone over the ground (drag_damage() only runs for a grabbed, unbuckled body lying on a turf) can
/// tear off an arm or leg that is already broken and mangled almost to nothing.
/mob/living/carbon/human/drag_damage(turf/new_loc, turf/old_loc, direction)
	. = ..()
	for(var/obj/item/bodypart/limb as anything in bodyparts)
		if(!(limb.body_zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)))
			continue
		if(!(limb.bodypart_flags & BP_BROKEN_BONES) || limb.get_damage() < limb.max_damage * MS13_DRAG_DISMEMBER_DAMAGE)
			continue
		if(!prob(MS13_DRAG_DISMEMBER_CHANCE))
			continue
		var/limb_name = limb.plaintext_zone
		if(limb.dismember(DROPLIMB_BLUNT, silent = TRUE))
			visible_message(
				span_danger("[src]'s mangled [limb_name] tears away as [p_theyre()] dragged across the ground!"),
				span_userdanger("Your mangled [limb_name] tears away as you're dragged across the ground!"),
			)
			return

#ifdef UNIT_TESTS
/datum/unit_test/ms13_mangled_limb_tears_off
	name = "TISSUE: A Limb With Bone And Muscle Destroyed Comes Off"

/datum/unit_test/ms13_mangled_limb_tears_off/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human/consistent)
	var/obj/item/bodypart/arm = H.get_bodypart(BODY_ZONE_L_ARM)
	var/obj/item/organ/bone/B = arm.get_bone_organ()
	var/obj/item/organ/muscle/M = locate() in arm.contained_organs
	B.applyOrganDamage(B.maxHealth)
	arm.receive_damage(DROPLIMB_MINIMUM_DAMAGE)
	sleep(1)
	if(arm.owner != H)
		return Fail("An arm came off with only its bone destroyed.")
	M.applyOrganDamage(M.maxHealth)
	arm.receive_damage(DROPLIMB_MINIMUM_DAMAGE - 1)
	sleep(1)
	if(arm.owner != H)
		return Fail("A graze took off a mangled arm.")
	arm.receive_damage(DROPLIMB_MINIMUM_DAMAGE)
	sleep(1)
	if(arm.owner == H)
		return Fail("A blow to an arm with its bone and muscle destroyed left it on.")
#endif
