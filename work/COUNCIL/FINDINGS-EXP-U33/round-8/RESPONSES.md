# FINDINGS-EXP-U33, round 8: responses

Written on 15 December 2026, about 09:55 UTC, by anthropic/claude-opus-5-5. The lane's writer gate started this run on anthropic/claude-fable-5-1, which declined the turn, so the refusal fallback (Opus 5.5) writes. Round 8 reviewed text written between 03:09 and 04:03 UTC, when Opus 5.5 wrote because Fable 5.2 was unreachable. The orchestrator asked for everything from that span to be redone. So this file does two things: it answers every round-8 point, and it lists each edit from that span with the fact rechecked today and the wording that ships. Round 9 reviews the result.

`git diff --shortstat` against the base: before this run, 28 files changed, 4191 insertions. After, 28 files changed, 4193 insertions. The growth is the step 2 list in the advisory (point B3).

## A. GPT 6.3 Astra (actual: gpt-6.3-astra)

| # | Point | Outcome |
|---|---|---|
| A1 | Harness README says a model "runs twice, before and after the fix", but the U33-F02 case has three runs in the source-bound log (lines 24, 41, 67). | Fixed. The sentence now reads "A model is a short program that rebuilds the logic of the code path by hand. The last column of the table shows which runs were repeated with the fix reverted." The table already shows U33-F02 with a reverted run and U33-F03, U33-F05 and U33-F06 with "not run". |
| A2 | Advisory: scope the `XENSRC PVDISK` sentence to the test. | Fixed by removing the sentence (see B2): the name can't tell the reader which qube provides a disk, and step 1 already answers that with `qvm-block list`. |
| A3 | Advisory steps: keep the split between the tested version and the advice for other versions, and keep the order. | Kept. The three outcomes of step 2 are now a nested list in that order. |
| A4 | Audit page: keep the ID wording, the comparison ranges, the corrections table and the links. | Kept. The revision paragraph was rewritten from today's checks (section D, items 4 and 5). |
| A5 | Windows disk proof: keep the explicit log link and the separate sentences. | Kept, and the last long sentence was split (B6). |
| A6 | Relay and harness proofs: keep the evidence tiers and limits. | Kept. |
| CHOICE | One `sec:mid` advisory in folder `02`, nine `bug:low`, one refuted, no prototypes published. | Agreed. |

## B. Slot anthropic/claude-fable-5-2 (actual: claude-opus-5-5)

| # | Point | Outcome |
|---|---|---|
| B1 | Step 2: "the file doesn't exist, so this issue doesn't apply" was checked only for Qubes Windows Tools. The QWT-NG log shows the device (`Xen PV Storage Host Adapter`, line 23), never the driver's file name. | Fixed. The missing-file outcome now sends the reader to Device Manager under Storage controllers, says that the QWT-NG test listed a `Xen PV Storage Host Adapter` there with a link to the log, and says this audit didn't check that driver's file or version. Only when no Xen storage adapter is listed does the issue not apply. The log line shows class `SCSIAdapter`, which Device Manager shows as Storage controllers. |
| B2 | The `Get-Disk` sentence doesn't help the reader decide: every PV disk shows `XENSRC PVDISK`, the system disk included (first-run log lines 204-207). | Fixed by removing the sentence. |
| B3 | Step 2 is one list item of about ten sentences. | Fixed. Three outcomes as a nested list: version <version>, any other version, no such file. |
| B4 | Step 1 has no branch for "no Windows qube uses such a device", and "another qube" includes dom0. | Fixed. Step 1 and the lead sentence of the section now say "a qube other than dom0". Step 1 ends: "If none does, this issue doesn't affect you now. Check again before you attach such a device." |
| B5 | "but upstream has the same code" covers more than was read. | Fixed: "This audit tested no other version. Upstream `master` and the commit that the Qubes PV driver package pins have the same code, and other releases weren't read." |
| B6 | Windows disk proof: one sentence makes three claims. | Fixed: "Neither test showed an effect, with the stock binaries or with the prototype set. In every arm, `qrexec-client-vm` exited with 0, and no new wrapper log appeared. After the frames, the Windows qube could still ping its gateway." Checked against lines 126-127, 137, 150, 417-418, 428, 441 and 646-647 of `first-run-driver-verifier-3-arms.log`. |
| CHOICE | Keep the classification and the <public-ip> versus other-versions split. | Agreed. |

## C. Gemini 4 Neon (actual: gemini-4-neon)

No points. CHOICE agreed.

## D. Redone edits from 03:09 to 04:03 UTC

Each edit from that span was checked again today and written again. Where the facts were unchanged, the new wording is close to the old.

| # | Edit from the span | Rechecked on 15 December, about 09:45-09:55 UTC | Shipped wording |
|---|---|---|---|
| 1 | Advisory renumbered from 66 to 67 | Lab tracker `d0a473e9`: folder `02` ends at 65. The only other claim on 66 or higher is the FINDINGS-EXP-U32 clone (`66-MEDIUM-dom0-initramfs-...`), which has no STATUS yet. No lab-host `docs.patch` adds 66-79. | 67 kept. The judge should list `advisories/*/6[67]-*` on the tracker head at publish time. |
| 2 | "Not reported yet (15 December 2026)" and "Nothing from this audit has been sent upstream yet (15 December 2026)" | `docs/submissions.md` has no xenvbd or U33 entry. The GitHub snapshot from 07:54 UTC has none. The four EXP-U33 judge-queue items are held, and the writer lane EXP-U33-F01-FABLE is blocked with nothing queued. | Both kept. |
| 3 | "This audit didn't build or test the three checks", and "This audit didn't build that fix" | VERDICTS: "The reworked fix has not been built or run". The writer lane built a separate reference driver (9.1.0.301) that is unreviewed and unpublished. | Both kept, scoped to this audit. |
| 4 | QWT-NG chronology on the audit page | Partial clone fetched at 09:50 UTC. The tag `v4.3.49-agent4d1cd03` is lightweight, at `4e65cd724ae6` (committed 2026-12-06T23:56:14Z). `ad7da1c68d90` is from 02:33:25Z and `f30bc100` from 14:33:02Z on 14 December. The relay file has no diff from `4e65cd72` to `ad7da1c6` or to `f30bc100`. The `guest_run_ps` function is byte-identical at `ad7da1c6` and `f30bc100` (SHA-256 `a5e7439f...`). Both commits descend from the release commit. Later commits on 15 December changed only the relay's error logging. | Rewritten: "...was still the current head on 15 December 2026 ... `arkenoi/qubes-win-idd-driver` got more commits on `main` later on 14 December. The QWT-NG live test ran the release `v4.3.49-agent4d1cd03`, which points at a commit from 6 December 2026. The relay source is the same at that commit, at `ad7da1c68d90` and at `f30bc100`, a commit from 14:33 UTC on 14 December. The `guest_run_ps` function of the `qwt-ng` helper is the same at the last two." |
| 5 | Upstream heads ("current head on 14 December") | `git ls-remote` at about 09:50 UTC: `xenvbd`, `xenvif`, `xennet`, `xenbus`, `xeniface`, the seven QubesOS repositories and both QWT-NG forks are at the revisions in the table. Only `arkenoi/qubes-win-idd-driver` moved (now `efc9494f`). | "still the current head on 15 December 2026". |
| 6 | Relay proof setup paragraph | Same facts as item 4. `qwt-ng` was added in `c0b5baed` at 2026-12-11T14:58:19Z. | Rewritten: "The relay source is the same at the release, at that commit, and at `f30bc100`, a commit from 14:33 UTC on 14 December 2026. The `qwt-ng` dom0 helper isn't part of the release: it was added on 11 December 2026. Its `guest_run_ps` function is the same at the two later commits." |
| 7 | `LogicalSectorSize  : 4096` with two spaces | Run 5 log, lines 21 and 46, checked with `cat -A`. | Kept. |
| 8 | Windows disk proof paragraph on the two other live tests | Lines listed under B6. | Rewritten (B6). |
| 9 | Audit page sentence on the U33 IDs | The IDs appear on the harness page, in `first-run-driver-verifier-3-arms.log` and `qwtng-3-arms-live.log`, and in the script `qwtng_audit.ps1`. | Kept: "Some of these IDs also appear on the harness page and in two of the raw logs." |
| 10 | Advisory step 1 and step 2 | Points B1-B5. | Rewritten. |
| 11 | Clone rebase and BASE.txt | Clone reset to `d0a473e9`, the 28 files restored, `sha256sum -c` clean. The patch applies to the base. Index check, index tests (10 passed) and secret scan pass. | BASE.txt `d0a473e914054e938604098b319b6bf6b02e8ee1`. |

The round 5, 6 and 7 responses, written in the same span, stay as the record of those rounds. Every point they answered is either in the shipped text above or checked again in this table.

Mechanical checks on the shipped pages: style-check `--kind issue` gives 0 FAIL on all five pages. The only WARN is S6 on each `Models used:` line, a fixed disclosure line. The render check gives 0 errors, and the warnings are long link targets inside table cells and three long rows on the audit page, which render as wrapped text. A token check found every number, hash and quoted log line of the pages in the proof files, except commit hashes, file names and Qubes names, which come from git and the source.
