# Council EXP-U63-F01-ISSUE, round 3 (prose): responses

Critics: GPT 6.3 Astra, Gemini 4 Neon and, as the spare, Gemini 4 Carbon (actual models per SUMMARY.md). Claude Fable 5.2 returned nothing. Carbon reviewed r3 as well. The revision that answers all three is `issue-title-r6.txt` and `issue-body-r6.md` (style-check: 0 failures, 1 warning on the `Models used:` line).

| Point (critic) | Outcome |
|---|---|
| Time source overstated (GPT B1) | Fixed. The summary says the qube "can get the system time", and Actual says "the time request now returns a timestamp". The proof page explains that dom0 passes `qubes.GetDate` to the clock qube while it runs. |
| "The Whonix rules in dom0 policy no longer apply" overstates which rules (GPT B2) | Fixed: "the dom0 policy rules that match those tags no longer apply to requests from the qube". |
| Reverse direction credits `sys-whonix` with dom0's refusal (GPT B3, Neon B2) | Fixed: "dom0 had denied its `sdwdate-gui.ConnectCheck` request before. After the change, `sys-whonix` answered it." |
| Files and apps sentence contradicts the live `OpenInVM` request before the change (GPT B4) | Fixed by moving it to the proof page, which shows the policy lines of both services (GPT's preferred option). |
| "a URL in another qube" overstates the earlier denial (Neon B1) | Fixed: "a URL in a non-Whonix qube". `80-whonix.policy:40-42` ask for disposables, other Whonix qubes and `@default`; only line 43 denies non-Whonix targets. |
| Title (GPT NB, Neon NB) | Fixed: "Running Whonix qube loses Whonix tags on a non-Whonix template change [sec:low]" (69 characters). Other tags such as `guivm-dom0` stay, so it names the Whonix tags. |
| Summary pronouns and the repeated release (GPT NB, Neon NB) | Fixed: "the `anon-vm` and `sdwdate-gui-client` tags of the qube", "Before the change, dom0 denied ... Now dom0 allows ...", "I reproduced both requests live". |
| Precondition sentence (GPT NB, Neon NB) | Fixed: "Use an R4.4 installation with `anon-whonix` based on `whonix-workstation-18`. It also needs a non-Whonix qube named `personal` and the `fedora-44-xfce` template." |
| Lead-in to the policy lines (GPT NB, Neon NB S10) | Fixed: "In the log of the policy daemon in dom0, the last request was denied because I clicked Cancel:" |
| "run first, before" (GPT NB) | Fixed: "The add-on handlers run before the `AppVM` handler pins the active template." |
| "I didn't demonstrate a Tor bypass or an IP address leak." (GPT NB) | Fixed. |
| Proof link after the fold (Neon NB) | Fixed: the proof line sits above the fold, so the fold is directly followed by the trailer (D2.6). |
| Code font for `fb2b66d8` and `AppVM` (Neon NB) | Fixed. The release line is split so that no sentence carries more than two identifiers. |
| Drop the cleanup lines at the end of the fold (Neon NB) | Rejected: round 2 asked for the fold byte for byte as logged (Neon B1, Carbon B4). Only the launcher's `rc=` lines are left out; the two cleanup lines are in the log and stay. |
| Design question and option (GPT CHOICE, Neon CHOICE) | Kept as one question to @ben-grande. Both critics prefer the owner fix in qubesd; the issue leaves the choice to the maintainer. |

## Gemini 4 Carbon

| Point | Outcome |
|---|---|
| B1: `sys-whonix` credited with dom0's refusal | Fixed in r5 (see GPT B3). |
| B2: the files and apps sentences have no anchor | Fixed in r5: moved to the proof page (see GPT B4). |
| NB: title wording | Fixed in r5: "loses Whonix tags on a non-Whonix template change". |
| NB: package names in the release line | Fixed in r6: `qubes-core-admin-addon-whonix` 4.4.0-1.4 and `qubes-core-admin-addon-kicksecure` 4.3.2-1.6. |
| NB: summary trade-off and repetition | Fixed in r5: the grounds and the limit stay, and the repeated sentences are cut. |
| NB: setup sentences | Fixed in r4. |
| NB: "were meant to" in Expected | Fixed in r6: "For that reason, ...#31 and ...#3 changed the add-ons to follow the active template." |
| NB: Actual wording, lowercase "dom0" opening a sentence | Fixed in r6: "The policy daemon log in dom0 shows the four decisions. The last one is my click on Cancel:", and "The dom0 desktop also shows ...". The time source stays as "returns a timestamp" (GPT B1: which branch of `qubes.GetDate` ran is not in the trace). |
| NB: cause sentences, `qubesd` in code font, why extension handlers run first | Fixed in r6: "In `qubesd`, the property code stores ...". "Extension handlers are attached to `LocalVM` (`qubes/ext/__init__.py#L98`), so they run before the `AppVM` handler pins the active template." |
| NB: fold shows no per-second denials | Fixed in r6: the fold preface says the policy daemon lines at the end are filtered to the time and URL requests. The per-second denials are on the proof page. |
| NB: "critique" in the model line | Fixed in r6: "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon", the step label of AGENTS.md rule 4. |
| CHOICE: template | Recorded for the priority judge (Minor bug report template for low, Bug report template for mid). |
