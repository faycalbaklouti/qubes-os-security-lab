# RESUBMIT-ISSUES-qi-6-11395, round 2 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, step sequence and the unlisted reopen step: accepted. Step 1 is a saved precondition ("Use a running qube (`work-test` below) with a net qube and at least one saved rule under "Limit outgoing connections to ..."."); the observations are their own steps (4 and 5); the reopen observation ("0 min") is removed from Actual, because it is secondary and raises a question (the rounding of the remaining seconds) the issue doesn't need to answer. The screenshot stays in the test record.
- B2, Carbon credited: accepted; the line names GPT 6.3 Astra and Gemini 4 Neon.
- B3, "every later save" and the undefined `N`: accepted. "So with the settings unchanged, clicking OK saves the rules again and starts a new full-access period." (line 410 adds the rule only while full access stays ticked); the summary says "for the duration you selected".
- B4, the video: rejected, as in round 1, with GPT on the other side. The video is the only evidence of the GUI interaction (tick, Apply, the wait, OK in the real window), which the traces don't show, and the user's media rule asks for a short video exactly for a sequence with a wait. It sits in Additional information as supporting material; the two listings in Actual stay the one example. The caption is shorter and in first person.
- NB "Reopened Qube Settings": removed (see B1).
- NB `+53s` in general present tense: accepted ("with `+53s` left in this run").
- NB paragraph 3 repeats and narrates: accepted ("I tested it in dom0 with pointer clicks in the real window, a throwaway qube and a throwaway net qube."); no "bare metal", no package repeat.
- NB state loading attributed to `apply_rules()`: accepted ("After saving, `apply_rules()` keeps the original firewall state and leaves `fw_changed` set"); the SHA appears only in the link.
- NB person shift: accepted ("since it takes your own second click").
- NB tense in the #11319 paragraph: accepted ("Here the first rule expires normally, and the window saves a new one.").

## openai/gpt-6.3-astra

- B1, "every later save": accepted (see Neon B3).
- B2, Carbon credited: accepted.
- NB title and release: kept.
- NB undefined `N`: accepted.
- NB security sentence: accepted in second person (see Neon NB); "It isn't a security issue, since ..." follows the form in vchan-xen#34.
- NB saved precondition: accepted.
- NB "check that the extra rule has expired": accepted (step 5).
- NB shorter cause sentence: accepted.
- NB caption in first person: accepted ("I drew the pointer, clicks and keys from the recording log ...").
- NB "0 min" link: rejected for the reason in Neon B1; the screenshot is one click away in the test record.
- NB evidence: kept (#11319, test conditions, README link, one fold).
