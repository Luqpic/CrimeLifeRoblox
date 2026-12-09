local LINES: { [string]: { string } } = {
	spot = { "Freeze! Police!", "Police! Don't move!", "Hands where I can see them!" },
	shotsFired = { "Shots fired!", "Taking fire!", "Shots fired, engaging!" },
	flankLeft = { "Flanking left!", "Moving left, cover me!" },
	flankRight = { "Flanking right!", "Going around the right!" },
	suppress = { "Suppressing!", "Keep their head down!", "I've got eyes on them!" },
	reload = { "Reloading!", "Cover me, reloading!" },
	lost = { "Lost visual!", "Where'd they go?", "Searching the area!" },
	radio = { "Dispatch, requesting backup!", "Officers need assistance!", "Send backup, now!" },
	backup = { "Backup's here!", "We're here, where are they?" },
	officerDown = { "Officer down!", "We lost one, stay sharp!" },
	suspectDown = { "Suspect down.", "Target's down." },
	warn = { "Drop the weapon!", "Put the gun down, now!", "Lower your weapon!" },
	calm = { "Easy. Keep it down.", "Smart choice." },
	hurt = { "Agh!", "I'm hit!", "Ugh!" },
	search = { "Checking over here.", "They went this way.", "Spread out, find them!" },
	-- arrests (2026-12-03, Wanted.Arrests)
	cuffsOut = { "Stop right there!", "You're coming with me!", "Hold it, you're under arrest!" },
	arrest = { "You're under arrest!", "Hands behind your back!", "Don't resist!" },
	-- mocking a cuffed suspect (2026-12-05 evening, developer: "give a ragebait speech by the polices mocking you"; picker
	-- "Cheeky, kid-safe roasts": no swearing, no threats; Wanted.Arrests takes turns among the officers near)
	roast = { "Nice getaway, champ.", "Should've stayed in school.", "Even my grandma runs faster.",
		"That's it? That was your big plan?", "Smile for the mugshot!", "Ten out of ten for effort. Zero for skill.",
		"You call that a crime spree?", "I've seen toddlers hide better.", "Tell it to the judge, buddy.",
		"Did you really think you'd get away?", "Another one for the wall of shame.", "Comfy? Get used to it.",
		"Wow. Caught by the slowest cop in town.", "Next time, try a disguise.", "Your crew left you, huh?",
		"Hope the loot was worth it." },
	escaped = { "Hey! Get back here!", "They slipped the cuffs!", "Ugh, my head!" },
}
