# Round 4 responses (FINDINGS-EXP-U43, prose)

Answered on 2026-12-15 by the lane's writer, Claude Opus 5.5 (routes anthropic and ai-gateway-anthropic; see NOTES.md). "Checked" means I read the raw file named. Every fix is in the page that owns the claim.

## GPT 6.3 Astra

BLOCKING

1. "The hub gains access" and "That separation is lost" (advisory 02 lines 3 and 5, lead-clone proof line 3). Fixed. Line 3 of both pages now says "This adds to what the hub can already do only if ...". Line 5 of the advisory says what the logs show (a managed qube of the hub on that network, with firewall rules it writes), then the inference with its modality: "So it can probably reach that network through the clone, but the tests showed the firewall change, not a connection."
2. Probes proof, "The first system ran the first step". Fixed. Checked `host-a/04-before.txt` lines 27-32: four names (missing, hub, guarded template, hidden lead) and the control, no qube outside AI space. The sentence now says "ran step 1 without the qube outside AI space, and the control".
3. Shared proof, "a template that qubes-mcp had not prepared". Fixed. Checked `host-b/03-after-first-patch-set-and-normal-use.txt` and `04-after-complete-probe-change.txt` line 30 ("no record ... this reads dom0's record, not the qube's disk"). Now "a template for which dom0 had no record that qubes-mcp prepared it".
4. Template proof, "the plan ... named no refusal". Fixed. Checked the logs (`plan=None` on 1.2.0, a plan text with the change) and `dom0/qmcp/proposals.py` lines 1688-1756 (the `plan` field is None unless qubes-mcp has a warning, such as an accept that will fail). Line 3, step 2 and the table now speak of the `plan` field and say it was empty.
5. Probes proof, "Each excerpt in `logs/` is cut from a full run log". Fixed: "The six excerpts in this table are cut from full run logs". The other four proofs keep their sentence, because their `logs/` folders hold only the six excerpts.

NON-BLOCKING

- Advisory 02 line 36, the list referred to before it is shown: fixed ("The command below also lists the leads of hidden projects.").
- Advisory 02 line 69, "A fix can show in three ways": fixed ("The project can fix this in one of three ways."). The tested shape stays named in the next paragraph.
- Advisory 03 line 15: fixed ("The logs record the changed file. How the tool rewrites it is read from its source, for those two path forms only.").
- Advisory 04 line 3: fixed. The quotation stays exact. The interpretation now carries its modality and its reason: "Its intent probably does, because the hub can use them to tell the qube of a hidden project from a name that doesn't exist."
- Advisory 04 line 54, the page as its own subject: fixed. The paragraph states the three facts and ends "So it is no workaround, and no other workaround was tested."
- Audit notes line 3: fixed ("The first two audit passes ran all five original findings live ...").
- Audit notes line 65: fixed ("The logs show that the hub opened the firewall of the clone. No packet was sent through it.").
- Template proof, "The accept is the operator's own action": fixed as "The operator must accept the proposal". I kept "accept" rather than "approve", because it is the project's term (`qmcp proposal accept`, W1).
- Shared proof line 3: fixed; it starts with what the records are.
- Shared proof line 96: fixed; the project's decision is left open ("The project would have to decide whether to change those expectations or the behavior.").
- Community index and the pending 01 advisory: out of scope for the page, handled for the publisher. A combined index would link a file that doesn't exist while only this patch is applied. SUMMARY.md tells the publisher what to do in either order: if the other lane's README is in the tree first, apply this patch without its folder README and let the documentation lanes add the three rows; if this one lands first, the other lane's plan drops its README hunk.
- Evidence layout, scope and attribution: no change asked.

CHOICE: 1B, 2B, 5B, 6B stand.

## Gemini 4 Neon

Gemini read the artifact of 11:33 UTC. Three of its points were already fixed for GPT: the forward reference in advisory 02, the first-system sentence of the probes proof, and the page as its own subject in advisory 04.

BLOCKING

1. Probes proof, "Why the answers differ": the policy mechanism was misstated. Fixed. Checked `policy/30-mcp-control.policy` at 9bf3b7d: AI space has no `qubes.GetDate` rule of its own (only the caller denies at lines 61-62), so Qubes OS 4.3's `90-default.policy` line 35 allows it for every target and sends it to dom0; target-side denies at lines 65, 73, 100, 105, 184 and 601 refuse it for the hub, leads, guarded, hidden, stopped and held qubes. Notifications from AI space: lines 387 (allow `@default`) and 388 (deny `@anyvm`). The hub: lines 621-622 allow `@default`, line 76 refuses hidden-project qubes, lines 65 and 73 stopped and held qubes, line 649 the rest. Checked the tag meaning in the A0 comment (lines 46-58). The paragraph is now three bullets that say this.
2. Advisory 02, item 2 and the `qvm-ls` command. Fixed. Item 2 now states only the condition. Beside the command: "The list also includes the leads of hidden projects, which the hub can't clone. The output doesn't say which project is hidden, so compare it with the projects you created as hidden." I offer no new command, because none was run on a test system.

NON-BLOCKING

- Notes page line 58: fixed ("On the second system the recorded error output of the accept is cut off before that point."). Checked `host-b/02-before.txt` lines 67-68.
- Probes proof line 37: already fixed (see GPT point 2).
- Probes proof, parser logs: fixed; the hub's notification call to `dom0` is refused in all three versions (checked both parser logs, `mcp-control` rows of the notification blocks).
- Shared proof, the 54 dom0 allows: fixed with the project's own words from policy section D2 ("the services a qube needs to boot and report itself, and its notifications"). Checked `host-a/02-policy-matrix.json`: 9 each of FeaturesRequest, GetRandomizedTime, Notifications, NotifyTools, NotifyUpdates and SyncAppMenus.
- Advisory 02 line 13: fixed; it names the one tag that rule A8 matches, `qmcp-lead`.
- Advisory 03, precondition: fixed ("It needs no setting beyond the install, because the policy file of qubes-mcp lets the hub and every project lead call this service", linked to policy lines 361 and 572 by the first). Line 15 was already rewritten for GPT.
- Lead-clone proof line 79: fixed ("as read from the policy file of the project and the example setup of its README").
- D0 points: fixed in the folder README (two possessives), advisory 02 ("The example setup of the README"), the shared proof ("the run of the second pass") and the files table (no semicolon). Advisory 04 line 54 was already fixed.
- File name `exp-u43`: rejected for this lane; the brief fixes the path. SUMMARY.md gives the publisher the rename and the five pages that link it.

CHOICE: n/a.

## Claude Fable 5.2

Its critique file is empty (1 byte at 11:41 UTC), so it counts as not done. council.py ran Gemini 4 Carbon in its place.

## Gemini 4 Carbon (replacement for Fable 5.2)

Carbon read the artifact of 11:33 UTC. Its line-35 point and the possessive points were already fixed for GPT and Neon.

BLOCKING

1. The precondition of the lead clone (advisory 02 lines 3, 15, 19, 35, notes line 64, lead-clone proof line 3). Fixed. I checked each part in the code at 9bf3b7d. `birth.resolve_egress` (birth.py 353-386) uses the hub's own net qube when it is enrolled and the birth egress only otherwise. `_spawn_template` (services.py 971-983) needs a template in reach. The hub has root in every managed qube that is not guarded, hidden, stopped or held (policy 584-585, A7 lines 179-184, A0 lines 65-76); A8 (146-147) refuses it only the firewall of a lead. A lead may spawn on its project's worker networks (policy 363, services.py 849-862). A0 refuses the hub stopped and held qubes. In the README the hub qube is created with the default net qube (line 238), and only `sys-ai-net` is enrolled, so the example gives the hub both the birth egress and the worker network. The advisory now lists the three ways as read from the code, says that the example setup gives the hub the first two, and adds stopped and held qubes to the exceptions. Item 3 of "Am I affected?" refers to those three ways and says that `qmcp check` prints the birth egress, which the hub uses only when its own net qube is not enrolled. The notes page and the proof say "no other way to get a qube with a firewall it writes on that net qube".

NON-BLOCKING

- Advisory 02 line 35 forward reference: already fixed.
- "Shown on ..." fragments: fixed in all three advisories ("The tests showed the bypass", "The tests showed the re-tint", "The probes were shown"; the checker needs the word for its "what was shown" slot).
- `of` chains: fixed ("three existing project tests", "the dom0 journal" on four lines, "the name-probes folder"). "It needs an action of the operator" is now "The operator must answer the dialog."
- Long subjects: fixed in advisory 03 line 5, advisory 04 line 27, the shared proof line 77 and the probes proof (the old-rules sentence).
- Pronoun antecedents: fixed in advisory 02 ("The five changes also adjust ..."), the folder README ("Each page also says ...") and the notes page ("The matrix lists 40 ...").
- Shared proof, the randomized call test: fixed. Checked `host-a/03-property-test.txt` (counts only) and the first pass's `covered-clean.md` line 35 (callers and targets, including `admin.vm.List` and `policy.Get`). The callers and targets are now attributed to the first pass's notes.
- Shared proof, the second KSM gloss: removed.
- Publication trade-offs: SUMMARY.md tells the publisher how to apply this patch in either order with the other lane's folder patch, and gives the rename of the notes page with its five incoming links.

CHOICE: 1B, 2B, 5B, 6B stand; the advisories stay neutral among fix shapes and name the one tested.

## Models line

The Fable 5.2 critique failed in this round, so no page names it as a reviewer. The text-review list on every page is GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (Opus 5.5 reviewed in rounds 1-3, Carbon in rounds 3 and 4).
