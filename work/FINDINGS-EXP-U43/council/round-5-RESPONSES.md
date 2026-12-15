# Round 5 responses (FINDINGS-EXP-U43, prose, arbiter round)

Answered on 2026-12-15 by the lane's writer, Claude Opus 5.5 (sixth run of the lane, see NOTES.md). Round 5 was the arbiter round of the council skill. GPT 6.3 Astra and Gemini 4 Neon gave valid critiques; Gemini 4 Carbon timed out after 900 s with an empty answer, so it counts as not done. I follow both rulings. "Checked" means I read the file or source line named, at qubes-mcp commit 9bf3b7d or in the published logs.

`git apply --stat` of the artifact: before 96 files changed, 6960 insertions(+) (round-5 artifact); after 96 files changed, 6964 insertions(+). The four added lines are the fourth way and the disk-limit line that both critics asked for in advisory 02, and the second policy link that Neon asked for in advisory 03.

## Rulings on the four disputed points

1. File name of the notes page. Both critics say maintainers would prefer a name without the lane ID, and both accept leaving the rename to the publisher because the brief fixed the path. Kept; SUMMARY.md gives the rename and the five pages that link the file.
2. Folder README not merged with the other lane's pending README. Both side with the author. Kept; SUMMARY.md tells the publisher what to do in either order.
3. "accept" as the project's term. Both side with the author. Kept, and the bare-noun uses are now verb phrases (Neon non-blocking 5).
4. Advisory 02 asks the reader to compare the lead list with the projects they created as hidden, instead of offering a command no test system ran. Both side with the author. Kept.

## GPT 6.3 Astra

BLOCKING

1. Advisory 02 lines 19-23 and 42-43: the alternatives were stated as sufficient conditions. Fixed in the advisory, with the same wording in the lead-clone proof. Checked `birth.py` 51-63 and 353-386 (`resolve_egress`), `services.py` 151-165 (`_clone_slot`: a lead's clone joins no slot, so only the lead's own enrolled net qube decides), 808-861 (`_lead_netvm`), 864-912 (`_birth_netvm`), 971-981 (`_spawn_template`), 1016-1018, 1123-1141 (`_clone_base`), 1327-1350 (`svc_spawn_disposable`), `core.py` 1241-1307 (`operand`, `reference`), `fleet.py` 4145-4157 and 4195-4217, the policy file (59-67, 73-76, 100, 141-147, 179-184, 361-363, 572-576, 582-588) and README 28-31, 106-113, 574-584 and 620-629. The list now opens "These are the ways found in the code. They were not tested, and the list may not be complete", and each item carries its conditions: a managed qube already on that net qube whose firewall the hub may write; a create from a template in AI space that isn't stopped, held or hidden from the hub, which goes on the hub's own net qube when that is an enrolled gateway and otherwise on the birth egress if that is set to an enrolled gateway; a disposable from a disposable template on that net qube; a worker made through the lead, which needs a lead and a template that aren't stopped or held. A line after the list says each create must also fit the disk limits of qubes-mcp. Item 3 of "Am I affected?" now reads "none of the ways listed above". The paragraph on the test runs now says that the logs don't show whether the setup offered the hub one of the other ways. Checked: the published logs record the birth egress as not set and the hub as offline, but not the worker networks of the test project, and the normal-use checks spawn `ai-hub-reg1` and write the firewall of `ai-hub-w1` without recording their net qubes (`host-a/05-after-and-normal-use.txt` 85-92).
2. Probes proof line 70 and advisory 04 line 27: "No such rule covers a qube outside AI space" is false for the hub. Fixed. Checked README 96-99 (AI space is every qube carrying `ai-managed`) and policy line 100 (`* * @tag:ai-managed mcp-control deny`). The proof now says "No such rule covered the ordinary outside qube used in the test", the advisory "but not the ordinary outside qube tested here". The hub keeps its own column.

NON-BLOCKING

- Round-4 points Astra 1 to 5 and Neon 1 and 2: resolved, kept as they are.
- W4/T7, probes proof line 5: fixed with the advisory's wording ("Its intent probably does, because the hub can use them to tell the qube of a hidden project from a name that doesn't exist.").
- W7/S6, advisory 02 line 3: fixed as "The hub gains something new only where it has no other way to get a qube on that net qube with a firewall that it writes." The same words are now in the lead-clone proof (line 3) and the notes page (corrected claims). I kept "a qube on that net qube with a firewall that it writes" instead of "control a qube's firewall on that network", because the list below it uses these words.
- W2/S3, advisory 03 line 15: fixed with the proposed sentence.
- W1/S3, template proof: fixed ("where qubes-mcp warns that accepting the proposal will fail").
- T2/T6, advisory 04: fixed. The paragraph now ends "The project's own policy tests fail with it, so it is no workaround. No other workaround was tested."
- Verdicts, placement, evidence layout, mitigation, upstream status and attribution: kept as ruled.

## Gemini 4 Neon

BLOCKING

1. Advisory 02 "three cases" (lines 19-23 and 43) and the lead-clone proof line 79. Fixed as in GPT 1. On the three sub-points: (1) the old first item is now the create from a template, with the template condition; disposables and clones take their source's net qube (checked `birth.py` 56-63, `services.py` 1018, 1224, 1340), which the disposable item states; (2) the fourth way, a disposable from a disposable template in AI space on that net qube, guarded ones included, is added (checked `core.py` 1285-1307, `birth.py` 18-19, `services.py` 1327-1340, policy 587); (3) the lead item now needs a lead that isn't stopped or held and an approved template, and says that from a disposable template the worker goes on that disposable template's net qube (checked policy 65-67 and 73-75, `services.py` 808-861, `fleet.py` 4145-4157, README 110-113). The case count is gone from advisory line 43 and proof line 79. I did not add a separate clone item: the hub can clone only a managed qube that it may operate (`core.operand`), and for any such qube on that net qube other than a lead the first item already applies, because the hub may write that qube's firewall directly.
2. Probes proof line 70. Fixed. (1) The item now opens "qubes-mcp has no rule that allows the clock service from AI space" (checked: the file's only clock rules are the caller-side denies on lines 61-62 and the hub's allows on 621 and 623). (2) The default-policy sentence says "for every target but dom0" (checked `90-default.policy` line 35 and qrexec's `AnyVM.match`, which returns `not is_dom0(other)`), and dom0 is now the first of the targets that rules of qubes-mcp refuse to AI space (policy line 398). The caller-side denies moved into one sentence before the list (non-blocking 3).

NON-BLOCKING

1. Advisory 03, `[policy-setfeature]`: fixed. The sentence links the hub's rule (line 572) and the leads' rule (line 361) separately.
2. Probes proof line 5: fixed as GPT W4, and the `of` chain is gone ("a promise in the qubes-mcp README").
3. Probes proof lines 71-72: fixed. A sentence before the list says that rules at the top of the file refuse both services to a stopped or held caller, whatever the target (policy 59-62, 66-67, 74-75). Item 3 now says "and the clock service also for the name `dom0`" (policy 623).
4. Audit-runs README line 102: fixed ("In `offline/harness-second-run.txt`, the second pass runs the five harness tests of the finding folders three times: ..."). Checked the file's three sections (BEFORE 9bf3b7d, AFTER first patch set, REVERTED 9bf3b7d).
5. "accept" as a bare noun: fixed in all four places and the table ("warns that accepting the proposal will fail", "says that accepting it will fail", row "Accepting the proposal", row "Tag `qmcp-guarded` afterwards", "accepting the proposal on 1.2.0 printed this", and on the notes page "the log cuts the error output of that step off before that point"). Checked `host-a/04-before.txt` 36-38 and `host-b/02-before.txt` 66-68: the `err=` output ends with the gate message on the first system and is cut off on the second.
6. Publisher actions: kept in SUMMARY.md.

## Gemini 4 Carbon

Timed out after 900 s with an empty answer. Counted as not done. The pages name Carbon as a text reviewer for rounds 3 and 4 only.

## Checks after the revision

`style-check --kind issue` on all 11 pages: 0 FAIL. The WARNs are the accepted ones: S6 on each one-line `Models used:` disclosure, and W12 in advisory 02 line 3, inside the exact policy quotation "A lead's firewall is the operator's". `render_md.py --check` on all 11 pages: 0 errors, 0 warnings. Advisory 02 rendered on desktop (light) and phone (dark), and I looked at the revised section. `scan_patch.py` on the rebuilt patch: no secret, e-mail address, IP address, instance ID or lab host name; the 10 hits are the links to the prescribed page name `exp-u43-2026-12-14.md`. The patch applies on tracker head `dc221b98`.

## Next

Round 6 checks only whether these points are resolved and whether the revision added a factual error.
