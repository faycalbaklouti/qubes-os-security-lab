# RESUBMIT-ISSUES-qi-6-11395, round 3 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. RESULT: clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking points). Gemini 4 Carbon completed a review for the first time, so the `review by` list must now name it; that and the factual non-blocking points below change the text, and round 4 checks it.

## openai/gpt-6.3-astra

- NB "allows all outgoing connections" goes beyond the test (no uplink, no traffic): accepted ("So the net qube applies a new rule allowing all outgoing connections for the duration you selected.").
- NB "It isn't a security issue, since it ...": accepted ("This isn't a security issue, because you have to click OK yourself in Qube Settings.").
- NB step 5 joins the wait and the check: accepted (steps 5 and 6).
- NB kept title, headings, release; both listings; cause with permalink and the #11319 distinction; verification sentence, video, fold and disclosure: kept as advised.

## ai-gateway/gemini/gemini-4-neon

- NB "I tested it" after another paragraph: accepted ("I reproduced the bug in dom0 ...").
- NB step 5: accepted (see GPT).
- NB the capture-mechanics clause and "recording log": accepted ("I drew the pointer, clicks and keys from the run log."). The sentence stays, because the media rule asks to say when the input overlay is drawn from the log.
- NB "keeps" implies active retention: accepted ("After saving, `apply_rules()` neither updates the firewall state it loaded nor clears `fw_changed`").

## ai-gateway/gemini/gemini-4-carbon

- NB structural decisions: kept.
- NB two visible examples: kept, with the reason given in rounds 1 and 2 (the video is the only evidence of the GUI interaction and sits in Additional information).
- NB pronouns: accepted (see GPT and Neon).
- NB run-specific "+53s left in this run": accepted ("with almost the full minute left"; the listing shows +53s).
- NB step granularity: accepted.
- NB "main" twice and the round-3 attribution: accepted; "The main branch has the same code" stays once with the permalink, and the line now names all three critics with completed reviews ("review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon").
