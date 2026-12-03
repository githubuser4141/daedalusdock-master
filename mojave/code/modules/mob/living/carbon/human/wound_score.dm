/// Bleeding that would take someone down to BLOOD_VOLUME_SURVIVE within this many seconds scores in full.
#define WOUND_SCORE_BLEED_SECONDS 120

/**
 * How badly hurt this person is, 0 (unhurt) to 100 (dead), for tests and admin Call Proc. Each part is 0-1 and they
 * stack the way independent odds do (1 - product of 1 - part), so two middling wounds add up without passing 100.
 * Returns list("score" = 0-100, then each part as 0-100).
 * ponytail: the part weights are a rough judgement of how much each system matters, not a model of the body;
 * tune them here if the score disagrees with how a person actually plays after the hit.
 */
/mob/living/carbon/proc/get_wound_score()
	var/list/parts = list()
	parts["brain"] = getBrainLoss() / BRAIN_DAMAGE_DEATH
	parts["blood lost"] = (BLOOD_VOLUME_NORMAL - blood_volume) / (BLOOD_VOLUME_NORMAL - BLOOD_VOLUME_SURVIVE)
	// Bleed rates are per life tick (2 seconds).
	var/bleed = get_total_bleed_rate() / 2
	parts["bleeding"] = bleed > 0 ? WOUND_SCORE_BLEED_SECONDS * bleed / max(blood_volume - BLOOD_VOLUME_SURVIVE, 1) : 0

	var/static/list/organ_weights = list(ORGAN_SLOT_HEART = 1, ORGAN_SLOT_LUNGS = 0.8, ORGAN_SLOT_LIVER = 0.4, ORGAN_SLOT_KIDNEYS = 0.3, ORGAN_SLOT_STOMACH = 0.2, ORGAN_SLOT_EYES = 0.2)
	var/organs_working = undergoing_cardiac_arrest() ? 0 : 1
	for(var/slot in organ_weights)
		var/obj/item/organ/O = getorganslot(slot)
		var/loss = O ? ((O.organ_flags & ORGAN_DEAD) ? 1 : O.damage / max(O.maxHealth, 1)) : (needs_organ(slot) ? 1 : 0)
		organs_working *= 1 - organ_weights[slot] * clamp(loss, 0, 1)
	parts["organs"] = 1 - organs_working

	parts["pain"] = getPain() / PAIN_AMT_PASSOUT
	parts["shock"] = shock_stage / SHOCK_MAXIMUM
	parts["oxygen"] = getOxyLoss() / 100
	var/bones_whole = 1
	for(var/obj/item/bodypart/part as anything in bodyparts)
		if(part.bodypart_flags & BP_BROKEN_BONES)
			bones_whole *= 0.7
	parts["broken bones"] = 1 - bones_whole
	parts["down"] = stat >= UNCONSCIOUS ? 1 : (body_position == LYING_DOWN ? 0.5 : 0)

	var/unhurt = 1
	for(var/name in parts)
		parts[name] = clamp(parts[name], 0, 1)
		unhurt *= 1 - parts[name]
		parts[name] = round(parts[name] * 100)
	. = list("score" = stat == DEAD ? 100 : round(100 * (1 - unhurt))) + parts

/// The score and its biggest parts, for a report line: "64 (bleeding 40, pain 30, organs 12)".
/mob/living/carbon/proc/wound_score_text(list/score = get_wound_score(), shown = 3)
	var/list/parts = score.Copy(2)
	sortTim(parts, GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
	var/list/out = list()
	for(var/name in parts)
		if(length(out) >= shown || !parts[name])
			break
		out += "[name] [parts[name]]"
	return "[score["score"]][length(out) ? " ([jointext(out, ", ")])" : ""]"

#undef WOUND_SCORE_BLEED_SECONDS

#ifdef UNIT_TESTS
/datum/unit_test/ms13_wound_score
	name = "BULLETS: Wound Score"

/datum/unit_test/ms13_wound_score/Run()
	var/mob/living/carbon/human/H = allocate(/mob/living/carbon/human/consistent)
	var/fresh = H.get_wound_score()["score"]
	if(fresh)
		Fail("An unhurt person scores [fresh]: [H.wound_score_text(shown = 9)].")
	H.adjustOrganLoss(ORGAN_SLOT_HEART, 15)
	var/heart = H.get_wound_score()["score"]
	H.adjustBloodVolume(-200)
	var/bled = H.get_wound_score()["score"]
	if(!(0 < heart && heart < bled && bled < 100))
		Fail("Scores don't climb with harm: heart [heart], then blood loss [bled].")
	H.death()
	if(H.get_wound_score()["score"] != 100)
		Fail("A dead person scores [H.wound_score_text()].")
#endif
