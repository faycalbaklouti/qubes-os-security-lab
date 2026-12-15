# RESUBMIT-ISSUES-qi-6-11395, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Neon and GPT 6.3 Astra (Gemini 4 Carbon timed out).

## ai-gateway/gemini/gemini-4-neon

- B1, unit-test claim on main not on the proof page: accepted. Now "The main branch (55a87fe) has the same code, but I didn't test it live.", which is what the proof README says.
- B2, cause without a permalink: accepted after checking the code. At 55a87fe, `apply_rules()` (qubesmanager/firewall.py lines 396-418) sets `fw_changed` by comparing with the state loaded when the window opened, writes the rules with a new full-access rule whose expiry is now + N minutes, and never clears `fw_changed` or updates that state. The sentence now says exactly that and links those lines. The unlinked "Apply doesn't reload the tab" is gone.
- B3, trailer: accepted.
- B4, D0 defects in steps, Actual and Additional information: accepted. Step 2 is split (five single-action steps, at most two code spans per sentence, "time left" instead of `+55s`); Actual names the actor ("After OK, the list has a new temporary accept rule with `+53s` left, and the net qube applies it again"), no `--raw` epoch; no semicolons; no "verbatim" line.
- B5, drop the video (D1c): rejected, with GPT's opposite view. The user's media rule (AGENTS.md 6a) asks for a short real-screen video when the bug is a sequence or timing that traces don't show; this one is Apply, a wait of more than a minute, then OK, and the video shows those clicks in the real window. The 36%/19% screenshot figure in ISSUES.md is an association, not a maintainer request. The caption is shortened, and "the run's own log" became "the log of the run" (W12). The attachment URL is already used in the live issue, so it is public.
- NB OK-only scope: accepted; the summary claims only OK after Apply, and the cause sentence describes the code.
- NB three sentences and the non-security sentence: accepted. "It isn't a security issue, since it takes the user's own second click in Qube Settings." (vchan-xen#34 form).
- NB tense and intro line of the tables: accepted; present tense, the intro line is gone, both listings stay as the decisive output.
- NB step 1 from a reproducible state: accepted.
- NB first person, one proof link: accepted ("I tested it in dom0 ..."; one README link visible, the raw log link stays in the fold).
- NB title WARN and #11160 citation: accepted; WARN answered in NOTES.md.

## openai/gpt-6.3-astra

- B1, unit test claim: accepted (see Neon B1).
- B2, "the next Apply or OK" and "stays unrestricted": accepted. The summary says the net qube applies a new allow-all rule that lasts N minutes from the OK click; a second Apply is not claimed.
- NB compact comparison instead of two listings: rejected. A hand-made comparison isn't output a reader can match against the log; the two listings are the few verbatim lines that show the rule gone and back (ISSUES.md rule 7).
- NB keep the video, link "0 min" to the screenshot: accepted; "0 min" links the screenshot in the test record.
- NB security wording: accepted (see Neon NB).
- NB steps: accepted.
- NB Expected/Actual actor: accepted.
- NB diagnosis permalink: accepted (see Neon B2).
- NB two different logs: accepted; the fold keeps its own raw-log link, the README links the other one.
- NB disclosure: accepted.

Decision: D1a (video kept, screenshot linked), D2a in three sentences, D3 with the permalink and the corrected main-branch sentence, D4.
