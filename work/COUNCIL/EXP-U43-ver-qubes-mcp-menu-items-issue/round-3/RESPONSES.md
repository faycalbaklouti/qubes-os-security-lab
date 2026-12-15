# Responses to council round 3: EXP-U43-ver-qubes-mcp-menu-items-issue

Writer of the round-4 text: Claude Opus 5.5, after the model switch at 18:47 UTC, revising the text Claude Fable 5.2 wrote. Round 4 runs with `--author anthropic/claude-opus-5-5`: GPT 6.3 Astra and Gemini 4 Neon are the independent critics, and Claude Fable 5.2 reviews a revision of its own text. Critics of round 3: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5.

## openai/gpt-6.3-astra

Blocking
1. "accepts any string" contradicts the length limit. Fixed: "`svc_set_feature` checks the length of the value but not the paths in it."
2. The comparison with #84. Fixed: "The Qubes PR skips only empty entries and entries with a slash, and it keeps names with two dots in a row valid." The PR text and its test (`org..example`) confirm both.
3. D3.5: shell one-liners that were not run as written. Fixed with your second option: the text shows the call as the script ran it, "`/usr/lib/qubes/qrexec-client-vm @adminvm qmcp.SetFeatureAIManaged` with this input", and the input in its own block. That command and input are what ran. The proof pages and the index use the same form; the one-liners and their byte check are gone.

Non-blocking
1. Title. Changed to "The hub or a lead can make dom0 recolour the dom0 user's PNG files [sec:low]": no ambiguous pronoun, and the bound is in the title. The refresh runs as the dom0 user (`qubes.UpdateAppMenusFor` lines 8-15), which the cause paragraph now says.
2. Sentence 1 and the example. Fixed: split; "I tested it with a PNG in the menu-icon directory of a qube outside AI space."
3. Name both keys. Fixed: "The code lets them set that feature and `default-menu-items` because each ...".
4. "so it needs nothing beyond such a qube". Fixed: "The agent only has to put a path into the `menu-items` feature of a qube it operates, which the hub and every lead can do."
5. "The test script made this call". Fixed: "In the lead, the test script ran ...", then "The script logged:".
6. Version repetition. Fixed: "I tested commit `9bf3b7d` with qubes-desktop-linux-common 4.3.1."
7. "Until a Qubes release has one". Fixed: "qubes-mcp can enforce its own rule whatever Qubes version is installed."
8. Heavy subject. Fixed: "The service could check both keys."
9. The build sentence. Fixed: split.
10. Fixture count. Fixed: the visible text keeps the implication ("A check on names would also change three existing tests, which set these features to dummy values"); the file and values are on the proof page.
11. Folds. Kept.
12. `TRACKER_SHA`. As `POSTING.md`.
13. Model line. Kept on one line.
14. The question. Fixed: "Should the service check both menu features, or would you rather drop them from the allowlist?" It asks about the behaviour, not about the prototype's exact rule.

Choice (validate both features in the service, keep valid selections): the question puts that first.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. The prototype rule and #84 were misstated. Fixed: "A prototype build accepted an empty value or `.desktop` file names separated by spaces. Each name had to start with a letter, a digit or `_` and use only letters, digits and `_ . + @ : -`. The build also refused control characters and names with two dots in a row." #84 as in Astra 2.
2. Dangling "these two feature keys"; the trigger. Fixed: sentence 4 names `menu-items` as the feature whose setting triggers the refresh; sentence 5 names both keys. The last sentences say I tested only `menu-items` and that Qubes copies `default-menu-items` of a template into `menu-items` of each qube created from it.

Non-blocking
1. The dom0-user bound. Fixed: in the cause paragraph and in the title; the proof page adds that the test PNGs were files of that user and that a path with a space can't be named.
2. Two heavy subjects. Fixed.
3. Light verbs. Fixed, in the text and in the first fold.
4. "any string". Fixed, as Astra 1.
5. Version and "qube" repetition. Fixed.
6. "allow-list". Fixed: "allowlist", as the repository spells it.
7. Proof page and judge checks. The proof page warning is listed in the lane note; the judge steps are in `POSTING.md`.

Choice (validate as `.desktop` names, removal as the alternative): as the question.

## anthropic/claude-opus-5-5

Non-blocking
1. Name the keys. Fixed.
2. The precondition sentence. Fixed with your wording, narrowed to `menu-items`.
3. Version once. Fixed.
4. Link the refresh. Fixed: "makes qubesd refresh the menu" links `qubesappmenusext/__init__.py` lines 202-209.
5. The build sentence. Fixed.
6. #84 empty entries. Fixed.
7. "that one". Fixed: "Qubes copies the `default-menu-items` of a template into the `menu-items` of each qube created from it."
8. Light verb. Fixed.
9. The leading character. Fixed.
10. Third fold. Kept, one fold per run.
11. `TRACKER_SHA` and the duplicate search. In `POSTING.md`; the judge repeats the search before posting.

Choice (issue first, service-side check preferred): as the text.

## Checks

`style-check.txt`: 0 failures. The one warning is the long `Models used:` line.
