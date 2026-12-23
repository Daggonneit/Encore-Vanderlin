/datum/job/inquisitor
	title = JOB_PRAFEKT
	alt_titles = list("Inquisitor", "Arbiter", "Witch-hunter", "Inquisitrix")
	unique_alt_honororary = TRUE
	alt_honorary = list("Inquisitor")
	alt_honorary_female = list("Inquisitrix, Inquisitor")
	department_flag = INQUISITION
	factions = list(FACTION_TOWN, FACTION_CHURCH)
	total_positions = 1
	spawn_positions = 1
	job_flags = (JOB_ANNOUNCE_ARRIVAL | JOB_SHOW_IN_CREDITS | JOB_EQUIP_RANK | JOB_NEW_PLAYER_JOINABLE)
	allowed_sexes = list(MALE, FEMALE)
	allowed_races = RACES_PLAYER_NONDISCRIMINATED
	//You MUST have an Elementalist or Salvationist character to start. Just so people don't get japed into Oops Suddenly Elementalist/Angrosian!
	allowed_patrons = list(/datum/patron/divine/centrist, /datum/patron/angros)
	tutorial = "You have been sent by the Pontifex of the Katholikos as a representative of the militant Katholikon's Inquisition upon Domotan Island. A wretched place, the security of the Elemental Pantheon is of great importance there more than ever. Officially, you are here on diplomatic business, and to help fend off the Daemonic forces imperiling the Island. Unofficially, you work to cast out the sinners from God's house. Heresy of all kinds must be corrected; from heretics that stray too far from doctrine, to poisoned fools that worship devils. The locals fear but respect you due to your ability to fight the Damonic, and Etgard's royalty tolerates you due to your aligned goals against the forces of Hell... but it is probably best to not let them peer too closely, nor for you too get too involved in their business either."
	cmode_music = 'sound/music/cmode/church/CombatInquisitor.ogg'
	selection_color = JCOLOR_INQUISITION
	allowed_ages = list(AGE_ADULT, AGE_MIDDLEAGED, AGE_OLD, AGE_IMMORTAL)
	spells = list(/datum/action/cooldown/spell/undirected/list_target/convert_role/adept)
	outfit = /datum/outfit/inquisitor
	display_order = JDO_PURITAN
	advclass_cat_rolls = list(CTAG_PURITAN = 20)
	give_bank_account = 30
	knows_the_town = TRUE
	known_by_the_town = TRUE
	bypass_lastclass = TRUE
	antag_role = /datum/antagonist/purishep

	mind_traits = list(
		TRAIT_KNOW_INQUISITION_DOORS
	)
	languages = list(/datum/language/oldunsundered, /datum/language/newunsundered)
	spells = list(
		/datum/action/cooldown/spell/undirected/call_bird/inquisitor
	)
	job_bitflag = BITFLAG_CHURCH

	exp_type = list(EXP_TYPE_INQUISITION)
	exp_types_granted = list(EXP_TYPE_INQUISITION, EXP_TYPE_COMBAT, EXP_TYPE_LEADERSHIP)
	exp_requirements = list(
		EXP_TYPE_INQUISITION = 900
	)

/datum/outfit/inquisitor
	abstract_type = /datum/outfit/inquisitor
	name = "Inquisitor"

/datum/job/inquisitor/after_spawn(mob/living/carbon/human/spawned, client/player_client)
	. = ..()

	add_verb(spawned, /mob/living/carbon/human/proc/suspect_heretics)
	add_verb(spawned, /mob/living/carbon/human/proc/torture_victim)
	add_verb(spawned, /mob/living/carbon/human/proc/faith_test)
	add_verb(spawned, /mob/living/carbon/human/proc/view_inquisition)

	var/holder = spawned.patron?.devotion_holder
	if(holder)
		var/datum/devotion/devotion = new holder()
		devotion.make_templar()
		devotion.grant_to(spawned)

	spawned.hud_used?.shutdown_bloodpool()
	spawned.hud_used?.initialize_bloodpool()
	spawned.hud_used?.bloodpool.set_fill_color("#dcdddb")
	spawned.hud_used?.bloodpool?.name = "Aspects' Grace: [spawned.bloodpool]"
	spawned.hud_used?.bloodpool?.desc = "Devotion: [spawned.bloodpool]/[spawned.maxbloodpool]"
	spawned.maxbloodpool = 1000
	spawned.AddComponent(/datum/component/bloodpool_regen, 0.5)

	var/datum/species/species = spawned.dna?.species
	if(!species)
		return
	species.native_language = "Old Unsundered"
	species.accent_language = species.get_accent(species.native_language)

/datum/job/inquisitor/remove_job(mob/living/carbon/human/spawned)
	. = ..()
	if(.)
		spawned.maxbloodpool = initial(spawned.maxbloodpool)
		spawned.hud_used?.shutdown_bloodpool()
		qdel(spawned.GetComponent(/datum/component/bloodpool_regen))


////Classic Inquisitor with a much more underground twist. Use listening devices, sneak into places to gather evidence, track down suspicious individuals. Has relatively the same utility stats as Confessor, but fulfills a different niche in terms of their combative job as the head honcho.

/mob/living/carbon/human/proc/torture_victim()
	set name = "Extract Confession"
	set category = "RoleUnique.Shared"

	var/obj/item/grabbing/I = get_active_held_item()
	var/mob/living/carbon/human/H
	if(!istype(I) || !ishuman(I.grabbed))
		return
	H = I.grabbed
	if(H == src)
		to_chat(src, span_warning("I won't torture myself!"))
		return
	if(!HAS_TRAIT(H, TRAIT_RESTRAINED) && !H.buckled)
		to_chat(src, span_warning("[H] needs to be restrained or buckled first!"))
		return
	if(H.stat == DEAD)
		to_chat(src, span_warning("[H] is dead already..."))
		return

	// Anti-spam check
	if(HAS_TRAIT(H, TRAIT_RECENTLY_TORTURED))
		to_chat(src, span_warning("[H] needs time to recover before being tortured again!"))
		return

	if(H.getShockStage() < SHOCK_STAGE_4)
		to_chat(src, span_warning("Not ready to speak yet."))
		return
	if(!do_after(src, 4 SECONDS, H))
		return
	if(!HAS_TRAIT(H, TRAIT_RESTRAINED) && !H.buckled)
		to_chat(src, span_warning("[H] needs to be restrained or buckled first!"))
		return
	if(H.stat == DEAD)
		to_chat(src, span_warning("[H] is dead already..."))
		return
	if(H.add_stress(/datum/stress_event/tortured))
		SEND_SIGNAL(src, COMSIG_TORTURE_PERFORMED, H)

		// Add torture cooldown
		ADD_TRAIT(H, TRAIT_RECENTLY_TORTURED, TRAIT_GENERIC)
		addtimer(TRAIT_CALLBACK_REMOVE(H, TRAIT_RECENTLY_TORTURED, TRAIT_GENERIC), 3 MINUTES)

		var/static/list/torture_lines = list(
			"CONFESS YOUR WRONGDOINGS!",
			"TELL ME YOUR SECRETS!",
			"SPEAK THE TRUTH!",
			"YOU WILL SPEAK!",
			"TELL ME!",
			"THE PAIN HAS ONLY BEGUN, CONFESS!",
		)
		say(pick(torture_lines), spans = list("torture"))
		H.emote("painscream")
		H.confession_time("antag", src)
		if(has_quirk(/datum/quirk/vice/addiction/sadist))
			sate_addiction(/datum/quirk/vice/addiction/sadist)

/mob/living/carbon/human/proc/faith_test()
	set name = "Test Faith"
	set category = "RoleUnique.Inquisition"

	var/obj/item/grabbing/I = get_active_held_item()
	var/mob/living/carbon/human/H
	if(!istype(I) || !ishuman(I.grabbed))
		return
	H = I.grabbed
	if(H == src)
		to_chat(src, span_warning("I won't torture myself!"))
		return
	if(!HAS_TRAIT(H, TRAIT_RESTRAINED) && !H.buckled)
		to_chat(src, span_warning("[H] needs to be restrained or buckled first!"))
		return
	if(H.stat == DEAD)
		to_chat(src, span_warning("[H] is dead already..."))
		return

	// Anti-spam check
	if(HAS_TRAIT(H, TRAIT_RECENTLY_TORTURED))
		to_chat(src, span_warning("[H] needs time to recover before being tortured again!"))
		return

	if(H.getShockStage() < SHOCK_STAGE_4)
		to_chat(src, span_warning("Not ready to speak yet."))
		return
	if(!do_after(src, 4 SECONDS, H))
		return
	if(!HAS_TRAIT(H, TRAIT_RESTRAINED) && !H.buckled)
		to_chat(src, span_warning("[H] needs to be restrained or buckled first!"))
		return
	if(H.stat == DEAD)
		to_chat(src, span_warning("[H] is dead already..."))
		return
	if(H.add_stress(/datum/stress_event/tortured))
		SEND_SIGNAL(src, COMSIG_TORTURE_PERFORMED, H)

		// Add torture cooldown
		ADD_TRAIT(H, TRAIT_RECENTLY_TORTURED, TRAIT_GENERIC)
		addtimer(TRAIT_CALLBACK_REMOVE(H, TRAIT_RECENTLY_TORTURED, TRAIT_GENERIC), 30 SECONDS)

		var/static/list/faith_lines = list(
			"Do you deny the Aspects?",
			"To whom do you swear?",
			"What Faith drives you?",
		)
		say(pick(faith_lines), spans = list("torture"))
		H.emote("painscream")
		H.confession_time("patron", src)

/// Verb for Inquisitors to recall people with the vice `/datum/quirk/vice/suspicion`
/mob/living/carbon/human/proc/suspect_heretics()
	set name = "Remember Suspects"
	set category = "RoleUnique.Inquisition"
	if(!mind)
		return
	mind.recall_targets(src, type="Ordos")

/mob/living/carbon/human/proc/confession_time(confession_type = "antag", mob/living/carbon/human/user)
	var/timerid = addtimer(CALLBACK(src, PROC_REF(confess_sins), confession_type, FALSE, user), 10 SECONDS, TIMER_STOPPABLE)
	var/static/list/options = list("RESIST!!", "CONFESS!!")
	var/responsey = browser_input_list(src, "Resist torture?", "TEST OF PAIN", options)

	if(SStimer.timer_id_dict[timerid])
		deltimer(timerid)
	else
		to_chat(src, span_warning("Too late..."))
		return
	if(responsey == "RESIST!!")
		confess_sins(confession_type, resist=TRUE, interrogator=user)
	else
		confess_sins(confession_type, resist=FALSE, interrogator=user)

/mob/living/carbon/human/proc/confess_sins(confession_type = "antag", resist, mob/living/carbon/human/interrogator, torture=TRUE, obj/item/paper/inqslip/confession/confession_paper, false_result)
	if(stat == DEAD)
		return
	var/static/list/innocent_lines = list(
		"I DON'T KNOW!",
		"STOP THIS MADNESS!!",
		"I DON'T DESERVE THIS!",
		"THE PAIN!",
		"I HAVE NOTHING TO SAY...!",
		"WHY ME?!",
		"I'M INNOCENT!",
		"I AM NO SINNER!",
	)
	var/resist_chance = 0
	var/false_confession_chance = 0
	var/is_innocent = TRUE

	if(resist)
		to_chat(src, span_boldwarning("I attempt to resist the torture!"))
		resist_chance = (GET_MOB_ATTRIBUTE_VALUE(src, STAT_INTELLIGENCE) + GET_MOB_ATTRIBUTE_VALUE(src, STAT_ENDURANCE)) + 10
		if(istype(buckled, /obj/structure/fluff/walldeco/chains))
			resist_chance -= 15
		if(confession_type == "antag")
			resist_chance += 25

	// Check if they're actually guilty
	if(confession_type == "antag")
		for(var/datum/antagonist/antag in mind?.antag_datums)
			if(length(antag.confess_lines))
				is_innocent = FALSE
				break
	else if(confession_type == "patron")
		if(ispath(false_result, /datum/patron))
			is_innocent = FALSE
		else if(length(patron?.confess_lines))
			is_innocent = FALSE

	// Calculate false confession chance for innocents under torture
	if(is_innocent && !resist)
		false_confession_chance = 100 - (GET_MOB_ATTRIBUTE_VALUE(src, STAT_INTELLIGENCE) + GET_MOB_ATTRIBUTE_VALUE(src, STAT_ENDURANCE)) // Low willpower = higher chance to falsely confess
		false_confession_chance = CLAMP(false_confession_chance, 20, 80) // Between 20-80%

	if(HAS_TRAIT(src, TRAIT_TORTURED))
		false_confession_chance = 0
		resist_chance = 0

	if(!prob(resist_chance))
		var/list/confessions = list()
		var/datum/antag_type = null
		var/is_false_confession = FALSE

		var/was_suspect = (real_name in GLOB.inquis_suspect_players)

		switch(confession_type)
			if("antag")
				if(!false_result)
					for(var/datum/antagonist/antag in mind?.antag_datums)
						if(!length(antag.confess_lines))
							continue
						confessions += antag.confess_lines
						antag_type = antag.type
						break

					// If innocent and failed to resist, chance of false confession
					if(!length(confessions) && prob(false_confession_chance))
						is_false_confession = TRUE
						// Pick a random antag type to falsely confess to
						var/static/list/false_antag_types = list(
							/datum/antagonist/bandit,
							/datum/antagonist/maniac,
							/datum/antagonist/archdevilcultist
						)
						antag_type = pick(false_antag_types)
						confessions += list("I... I AM GUILTY!", "YES! I CONFESS!", "I DID IT!")

			if("patron")
				if(ispath(false_result, /datum/patron))
					var/datum/patron/fake_patron = new false_result()
					if(length(fake_patron.confess_lines))
						confessions += fake_patron.confess_lines
						antag_type = fake_patron.type
				else
					if(length(patron?.confess_lines))
						confessions += patron.confess_lines
						antag_type = patron.type

					// If innocent and failed to resist, chance of false confession. If was_suspect is true, they cannot falsely confess
					if(!length(confessions) && prob(false_confession_chance) && !was_suspect)
						is_false_confession = TRUE
						var/static/list/false_patron_types = list(
							/datum/patron/inhumen/deceivers,
							/datum/patron/inhumen/envy,
							/datum/patron/inhumen/archdevils
						)
						antag_type = pick(false_patron_types)
						confessions += list("I WORSHIP THE FORBIDDEN!", "I FOLLOW THE DARK PATH!", "I AM A HERETIC!")

		// Apply stress penalties for torturing innocents/faithful
		if(torture && interrogator && confession_type == "patron" && !was_suspect)
			var/datum/patron/interrogator_patron = interrogator.patron
			var/datum/patron/victim_patron = patron
			switch(interrogator_patron.associated_faith.type)
				if(/datum/faith/divine_pantheon)
					if(ispath(victim_patron.type, /datum/patron/divine))
						interrogator.add_stress(/datum/stress_event/torture_small_penalty)
					else if(victim_patron.type == /datum/patron/godless/naivety)
						interrogator.add_stress(/datum/stress_event/torture_small_penalty)
					else if(istype(victim_patron, /datum/patron/divine/centrist))
						interrogator.add_stress(/datum/stress_event/torture_large_penalty)

		if(length(confessions))
			if(torture)
				say(pick(confessions), spans = list("torture"), forced = TRUE)
			else
				say(pick(confessions), forced = TRUE)

			// If person was a suspected heretic with `vice/suspicion`, reward TRIUMPH and remove them as suspect
			if(was_suspect)
				GLOB.inquis_suspect_players -= real_name
				playsound(interrogator, 'sound/misc/otavasent.ogg', 100, FALSE, -1)
				to_chat(interrogator, span_notice("You were able to investigate someone who your compatriots suspected of heresy, and settled the matter beyond any doubt. A true TRIUMPH!"))
				interrogator.adjust_triumphs(1)

			var/obj/item/paper/inqslip/confession/held_confession
			if(istype(confession_paper))
				held_confession = confession_paper
			else if(interrogator?.is_holding_item_of_type(/obj/item/paper/inqslip/confession))
				held_confession = interrogator.is_holding_item_of_type(/obj/item/paper/inqslip/confession)

			if(held_confession && !held_confession.signed)
				// Mark if this is a false confession
				if(is_false_confession)
					held_confession.false_confession = TRUE
					to_chat(interrogator, span_danger("Something seems off about this confession..."))

				switch(antag_type)
					if(/datum/antagonist/bandit)
						held_confession.bad_type = "AN OUTLAW OF THE THIEF-LORD"
						held_confession.antag = initial(antag_type:name)
					if(/datum/patron/inhumen/deceivers)
						held_confession.bad_type = "A FOLLOWER OF THE DECEIVERS"
						held_confession.antag = "worshiper of " + initial(antag_type:name)
					if(/datum/antagonist/maniac)
						held_confession.bad_type = "A MANIAC DELUDED BY MADNESS"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/assassin)
						held_confession.bad_type = "A DEATH CULTIST"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/archdevilcultist)
						held_confession.bad_type = "A SERVANT OF HELL"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/archdevilcultist/leader)
						held_confession.bad_type = "A SERVANT OF HELL"
						held_confession.antag = initial(antag_type:name)
					if(/datum/patron/inhumen/envy)
						held_confession.bad_type = "A FOLLOWER OF THE FORBIDDEN ONE"
						held_confession.antag = "worshiper of " + initial(antag_type:name)
					if(/datum/antagonist/werewolf)
						var/datum/antagonist/werewolf/werewolf_antag = mind.has_antag_datum(/datum/antagonist/werewolf, TRUE)
						if(werewolf_antag.transformed)
							return
						held_confession.bad_type = "A BEARER OF ERDL'S CURSE"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/werewolf/lesser)
						var/datum/antagonist/werewolf/werewolf_antag = mind.has_antag_datum(/datum/antagonist/werewolf, TRUE)
						if(werewolf_antag.transformed)
							return
						held_confession.bad_type = "A BEARER OF ERDL'S CURSE"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/vampire)
						held_confession.bad_type = "A SERVANT TO THE BLOOD THIRST"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/vampire/lord)
						held_confession.bad_type = "THE BLOOD-LORD OF THE WILD PLACES"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/vampire/lord/daewalker)
						held_confession.bad_type = "THE DAEWALKER, TRAITOR OF THE CHURCH"
						held_confession.antag = initial(antag_type:name)
					if(/datum/antagonist/vampire/lords_spawn)
						held_confession.bad_type = "AN UNDERLING OF THE BLOOD-LORD"
						held_confession.antag = initial(antag_type:name)
					if(/datum/patron/inhumen/archdevils)
						held_confession.bad_type = "A WORSHIPPER OF THE DAEMONIC"
						held_confession.antag = "worshiper of " + initial(antag_type:name)
					if(/datum/patron/godless/godless)
						held_confession.bad_type = "A DAMNED ANTI-THEIST"
						held_confession.antag = "worshiper of nothing"
					if(/datum/patron/godless/autotheist)
						held_confession.bad_type = "A DELUSIONAL SELF-PROCLAIMED GOD"
						held_confession.antag = "worshiper of nothing"
					if(/datum/patron/godless/defiant)
						held_confession.bad_type = "A DAMNED CHAINBREAKER"
						held_confession.antag = "worshiper of nothing"
					if(/datum/patron/godless/dystheist)
						held_confession.bad_type = "A SPURNER OF THE DIVINE"
						held_confession.antag = "worshiper of nothing"
					if(/datum/patron/godless/naivety)
						held_confession.bad_type = "AN IGNORANT FOOL"
						held_confession.antag = "worshiper of nothing"
					if(/datum/patron/inhumen/hertannea)
						held_confession.bad_type = "A FOLLOWER OF THE REMORSELESS RUINER"
						held_confession.antag = "worshiper of " + initial(antag_type:name)
					else
						return

				if(HAS_TRAIT_FROM(src, TRAIT_CONFESSED_FOR, held_confession.bad_type))
					say("I have confessed!", forced = TRUE)
					return
				ADD_TRAIT(src, TRAIT_HAS_CONFESSED, TRAIT_GENERIC)
				ADD_TRAIT(src, TRAIT_CONFESSED_FOR, held_confession.bad_type)
			return
		else
			if(torture)
				say(pick(innocent_lines), spans = list("torture"), forced = TRUE)
			else
				say(pick(innocent_lines), forced = TRUE)
			return
	to_chat(src, span_good("I resist the torture!"))
	say(pick(innocent_lines), spans = list("torture"), forced = TRUE)
	return

/datum/job/advclass/puritan
	exp_types_granted = list(EXP_TYPE_INQUISITION, EXP_TYPE_COMBAT, EXP_TYPE_LEADERSHIP)
	factions = list(FACTION_INQUISITION, FACTION_TOWN, FACTION_CHURCH)
