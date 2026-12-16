# Round 3 responses (author: Claude Opus 5.5)

Result of the round: clean, 40 cuts applied, 3 not found, and the reader restated the lead. This was the last round. As the council's next step says, I took the cut text and restored only required facts: the security grounds, a behaviour change, the evidence tier, and the one case a reviewer would assume was tested. I also rejected four cuts, each with its reason below. No other edits followed.

## Cuts

| # | Cut | Answer |
|---|---|---|
| 1 | advisory, "A test ... showed this" | rejected: the cut drops the word for "what was shown" from the security grounds, and the style check then fails the advisory. The same cut was answered this way in round 2. |
| 2 | "The documented way to remove the GUI domain" | accepted as written |
| 3 | "How it was proven" row | accepted, with "Live" kept at the start: the evidence tier must stay explicit (live run, not a model) |
| 4 | "But the state only adds the lines" | accepted as written |
| 5 | "Those two were checked as policy decisions only" | accepted as written |
| 6 | the fix's behaviour | accepted in substance, and made exact. The PR body, rewritten on 16 Dec at 07:29 UTC with the same head commit, says the state "removes only lines in the exact form it writes, whoever added them". The page now says: "The fixed state adds the lines for the configured permission and removes the qube's lines for the other one. It removes only lines in the exact form it writes, whoever added them." (a behaviour change) |
| 7 | technical details row on the revert | accepted as written |
| 8 | notes lead, Salt and forum sentence | accepted as written |
| 9 | "where possible" | accepted as written |
| 10 | "in a KVM virtual machine" | accepted as written |
| 11 | finding 02 bullet | accepted as written |
| 12 | "Each patch applies to qubes-doc" | accepted as written |
| 13 | "The record of the checks lists" | accepted as written |
| 14 | revert record, the result in the lead | rejected: it is what was shown, and the brief asks every proof README to open with that. It is also the demonstration behind the revert part of the advisory. |
| 15 | "This is the second part of the advisory" | accepted as written |
| 16 | "The first part, rights that stay after they are lowered" | accepted, worded "For rights retained after the permission is lowered, see". The cut's "downgrade" means a package downgrade in Qubes OS, which is not what happens here. |
| 17 | "The pull request for the first part" | accepted as written; the links before it now name the part |
| 18 | verifier's prototype row | accepted as written |
| 19 | the other lab's USB qube | accepted, with "The USB qube of the other lab" as an `of` phrase (W12: the cut had two possessives in one sentence) |
| 20 | record of the checks, first sentence | accepted; the title states the scope |
| 21 | "The findings of the same audit ..." | accepted as written |
| 22 | "That is our earlier report below." | accepted |
| 23 | "Two more points come from how dnf works" | accepted as written |
| 24 | "The verifier repeated the check on its own lab." | accepted as written |
| 25 | USB lead | not applied by the script (escaped quotes), so the reader read the original; kept |
| 26 | "Each arm only assigned the device." | accepted as written |
| 27 | "The verifier read the logs and the page again" | accepted as written |
| 28 | "The top of the page gives an example" | accepted as written |
| 29 | "The patched and reverted arms are in ..." | accepted |
| 30 | pvgrub lead sentence | rejected, as in rounds 1 and 2: without it the page opens with a command line, and the style check warns about a lead that names code |
| 31 | "The verifier repeated both points" | accepted as written |
| 32 | update page lead | not applied by the script (escaped quotes), so the reader read the original; kept |
| 33 | "On the shared lab, `--targets` replaced" | accepted as written |
| 34 | highstate lead with the top file's name | rejected, as in round 2: it puts a code name into the first sentence |
| 35 | "The top stays enabled in two cases:" | accepted as written |
| 36 | arkenfox, the guide's title | not applied by the script (escaped quotes), so the reader read the original; kept |
| 37 | "A file `autoconfig.js` then points" | accepted as written |
| 38 | "The real arkenfox file was not reviewed." | accepted as written |
| 39 | Kali, how the key is fetched | accepted as written |
| 40 | "The guide warns, correctly," | accepted as written |
| 41 | live mode, "The guide and script contradict that claim" | accepted in a shorter form, not deleted: "That doesn't hold for an attacker with root in dom0." This is the page's finding, and the sentence after it is its reason. |
| 42 | "Each point follows from the guide's text" | accepted as written |
| 43 | "The live modes don't stop a deliberate attacker" | accepted; the lead now states that limit (cut 41) |

## Reader, answer 5

- Do the linked logs, scripts and patches exist? Yes. They are in the full `docs.patch` (82 new files) or, for the 15-check record, already in the tracker. `render_md.py --check` found no broken link on any page.
- Does the evidence support "Every Admin API call from a later qube with that name was then refused"? No, only the calls the labs tried: the finder's three policy decisions with two live calls, and the verifier's four live calls. The advisory now says "Each Admin API call that they then tried from a later qube with that name was refused", and the revert record's table says "every call tried is refused". This is the one case a reviewer would assume was tested.
- Why isn't the revert part reported upstream? That is a decision for the judge, not part of this page set. SUMMARY.md lists it as a follow-up, and the advisory states the current state ("This part has not been sent upstream").

## Reader, answer 6

Every quoted sentence is kept. Each holds a fact these pages must carry:

- The boundary and precondition: security grounds.
- The overview sentences of the notes page: the verdicts.
- The scope sentence: what was audited.
- The excerpt sentence: a disclosure about a log.
- The unpublished change: a correction to the first report.
- The patch build and tracker sentences: validity and where the finding went.
- The timing sentence: the KSM context.
- The scrub statement and the disclosure.

## Reader, answer 7

Tracker pages have no "Testing and verification" fold. No change.
