# Round 4: answers to every point

Written by Claude Opus 5.5 on 14 Dec 2026, in two turns where Claude Fable 5.2 declined (refusal fallback). The session record shows the model of each step: the revision of `comment.md` and the README at 22:24 UTC came from `anthropic/claude-opus-5-5`. That turn then failed on its provider and was declined on a second route. The rechecks, the three README fixes at 22:36 UTC and this file came from `ai-gateway-anthropic/claude-opus-5-5`. The fallback note for the second turn named GPT 6.3 Astra, but no GPT message is in the session record, so nothing here is credited to GPT.

Round 4 judged the texts as revised after round 3 (comment sha256 e34c0d00..., README sha256 c83f6390...). Result: GPT 6.3 Astra, 2 blocking points, "blocks submission". Gemini 4 Neon and Claude Fable 5.2, no blocking point, "ready after the non-blocking changes". All three chose option A, one top-level comment. Four rounds have run, so the next round is the arbiter round of step 5 of the council skill.

Size, `style_check.py`: the comment has 327 visible words before and 333 after (the proof link moved to its own line). The README has 1484 before and 1636 after. The README grew because the critics asked for the cleanup failure, the logs of the other two installs, the byte-code caches, and the time of the KSM reading.

## GPT 6.3 Astra

Blocking:

1. README line 3, "No released Qubes OS has the feature: it exists only in the pull request," claims more than was checked. **Fixed.** The page now says only what was checked: "The extension is new in the pull request: neither the `release4.3` nor the `main` branch had it on 14 Dec." I checked `git ls-tree` at d092db8b (release4.3, version 4.3.55) and at a9419362 (main): no `qubes/ext/sriov.py`. `git ls-remote` at 22:31 UTC showed both heads unchanged. The live runs name the tested package (qubes-core-dom0 4.3.53). The Limits line no longer repeats the branch statement.
2. README, "The last line puts the packaged files back and removes the test qubes," hides the failure in `99-cleanup.log`. **Fixed.** Now: "The last line put the packaged Python files back and removed the test qubes. It could not remove the two VFs, which stayed until the test system was shut down. The error was `Operation not permitted` ([99-cleanup.log](live/99-cleanup.log))." That log has this at lines 19-21: the error, `sriov_numvfs=2`, and `test qubes left: 0`. `install-stock.log` shows the three packaged Python files back, no `sriov.py`, and no entry point.

Non-blocking:

- "the disposables of a template that it brings in" mixes up two Qubes objects. **Fixed** in both texts. They now say "disposable template", as the glossary and the PR body do.
- The comment is too long; move the manual quotation, the journal excerpt and the #904 precedent to the proof page. **Not applied; an open point for the arbiter round.** The manual sentence and the policy sentence are the boundary ground. The user's standing rule (14 Dec) and CLARITY-RULES step 2 want that ground in the first lines of a security note. The journal excerpt is the one example of decisive verbatim lines that CLARITY-RULES step 2 and D1.3 ask to keep visible. The manual line is also the documented promise: an unsourced paranoid-mode expectation drew "I'd say currently it works as intended" on [qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602). Claude Fable 5.2 judged the length right in this round ("No further cut; add nothing"). The #904 sentence is the one known idiom, given with its cost. Rounds 1, 2 and 4 kept it.
- README line 3 makes the proposal the subject, and "each new disposable" sounds unconditional. **Fixed in part.** The first sentence now puts the effect in the main clause and the condition after it ("once the open pull request ... is applied"). The mechanism sentence is conditional: "When a disposable template has it, dom0 assigns each new disposable of that template a free ... VF with the ID that the feature names." "The pull request adds the feature `sriov-pool`" stays. That sentence is about someone else's PR, not about our own text (T6).
- "Each run removes `pool-dvm`" is too absolute. **Fixed:** "Each run restored the same backup in paranoid mode."
- "The private volume of the template was empty" goes beyond the logs. **Fixed** with the critic's wording: the backup listed a size of zero for the disposable template, and the runs did not test running code from a backup.
- The KSM statement rests on an unlinked note. **Fixed:** "KSM was off in dom0 (`ksm_run=0` in the first lines of each log) and on at the KVM host, read there at 21:04 UTC after the runs."
- Keep the two tables, the skips, the marked excerpt and the linked logs. **Kept.**
- Keep the permission question and the management-qube trade-off; leave other defects out. **Kept.**
- Keep both disclosure lines. **Kept.**

## Gemini 4 Neon

No blocking point. Non-blocking:

- Comment sentence 1 opens with the frame "With this PR," (S1, T1). **Fixed:** the main clause comes first and "once this PR is merged" ends the sentence.
- Neither text uses "disposable template". **Fixed** (see GPT above).
- "Without this PR, the same steps gave..." suggests the stock run also booted the disposable. **Fixed:** "Without this PR, the same restore and workaround gave a disposable with no PCI device assigned."
- README, "the property" has no referent. **Fixed:** "the Admin API handlers that set `sriov-pool` and `template_for_dispvms`".
- README Limits: "For the fix" has no antecedent, and "these three packaged files" is unclear. **Fixed:** "With the fix for QubesOS/qubes-issues#9963 it also replaces ..." and "the three files that the script replaces".
- README opening is unconditional. **Fixed** (see GPT above).
- README tense, and "each run removes". **Fixed:** past tense for the recorded runs ("restored", "created", "started with it", "listed it").
- README cleanup: link the log and say that the VFs remained. **Fixed** (GPT blocking point 2).
- Comment: put the proof link on its own line. **Fixed.**

## Claude Fable 5.2

No blocking point. Non-blocking:

- "disposable template" in both texts, including the README's Boundary bullet. **Fixed.**
- README first sentence: give the scope, because the page is read on its own. **Fixed another way.** The scope sits at the end of the main clause, not in a leading frame, so Gemini's S1 point is met too.
- Precondition reads as if the victim must have set up a pool. **Fixed**, close to the critic's wording: "dom0 has the extension from the pull request and a free VF with the vendor and device ID that the backup names ... The user doesn't need to have set `sriov-pool` on any qube, because the backup brings it. Paranoid mode is opt-in, and dom0 has VFs only if the user created them on an SR-IOV device."
- Comment S3, "The protected tags of #904 use the same kind of check." **Fixed:** "For protected tags, qubesd already accepts changes only from dom0 (#904)."
- Comment W6: add "But". **Fixed.**
- Comment: proof link on its own line. **Fixed.**
- README: the check also copies the `PROHIBITED_FEATURES` handler. **Fixed:** "It has the name and message of the handler for `PROHIBITED_FEATURES` in `qubes/ext/admin.py`, and the dom0 exemption of the tag check next to it, which QubesOS/qubes-core-admin#904 extended."
- README: explain the byte-code caches in `rpm -V`. **Fixed.** I used `firewall` and `audio` as the examples (`install-stock.log` lines 25-29), modules that no script replaced, instead of `gui.pyc`: the fix run did replace `gui.py`.
- README: `01-vfs.sh` takes the NIC from sys-net, and the cleanup left the VFs. **Fixed:** "The first script shuts down sys-net, sys-firewall, sys-whonix and sys-usb, then creates the VFs ..." The cleanup failure is stated as in GPT point 2.
- "Each run removes `pool-dvm`". **Fixed** (see GPT above).
- Link the other two install logs and the two diffs. **Fixed.**
- Length: no further cut. **Agreed.** The disagreement with GPT goes to the arbiter round.
- The rest matched the logs, scripts, diffs and source lines. **No change.**
- Not checked by the critic: the comment bodies on #1013, #1025 against `fix-9963.diff`, KSM, and the files that were not inputs. Each was checked in this lane, with a source. The thread was re-read from the dump of 16:28 UTC; the head and comment count were re-checked at 20:42 and 22:31 UTC; the judge re-reads the live thread before posting. `fix-9963.diff` was compared with the non-test hunks of 95f0680a at 19:17 UTC. KSM was read on the host at 21:04 UTC. The README's commands were run from a fresh clone at 20:5x UTC: the unit tests gave the published results, and `make-payload.sh` gave the installed sha256 list.

## Open points for the arbiter round

1. Does the revision resolve GPT's two blocking points?
2. The comment's length: GPT wants the manual quotation, the journal excerpt and the #904 sentence moved to the proof page; Claude Fable 5.2 wants no further cut. Which side would the maintainers of QubesOS/qubes-core-admin take?
