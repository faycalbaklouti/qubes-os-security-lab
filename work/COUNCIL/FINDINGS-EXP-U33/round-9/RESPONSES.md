# FINDINGS-EXP-U33, round 9: responses

Written on 15 December 2026, about 14:55 UTC, by anthropic/claude-opus-5-5. The writer gate started this run on Opus 5.5 at 14:36:34 UTC because Fable 5.2 and Fable 5.1 did not answer, which the 15 December writer rule allows.

Round 9 is incomplete and doesn't count as a review. Only Gemini 4 Neon returned a critique (no blocking points, four non-blocking points). GPT 6.3 Astra returned only its one-line routing sentence (189 bytes), and the slot for Claude Fable 5.2 wrote no answer. So round 10 reviews the final text, and this file answers Neon's points and lists every edit made since round 8's inputs, the last text a complete round reviewed.

## A. Gemini 4 Neon (actual: gemini/gemini-4-neon)

| # | Point | Outcome |
|---|---|---|
| N1 | Advisory paragraph 2 says QWT-NG and the upstream packages install `xenvbd.sys`, but the QWT-NG log shows only a `Xen PV Storage Host Adapter` device, and no upstream binary package was checked. | Fixed in run 8 (12:55 UTC). The sentence now reads "Qubes Windows Tools installs that driver, which comes from the upstream Xen PV drivers. The QWT-NG test qube had a Xen PV storage adapter too, but this audit didn't check which driver it uses." Checked again today: line 23 of `qwtng-3-arms-live.log` is `SCSIAdapter OK Xen PV Storage Host Adapter XENBUS\VEN_XP0001&DEV_VBD\_`, with no file name or version. |
| N2 | The workaround's verify sentence still says "another qube", which includes dom0. | Fixed in run 8: "The Windows qube should use no device from a qube other than dom0." |
| N3 | Step 2, second bullet, has a 12-word subject. | Fixed in run 8: "The same code is in upstream `master` and in the commit that the Qubes PV driver package pins. Other releases weren't read." |
| N4 | The audit page says `arkenoi/qubes-win-idd-driver` moved only on 14 December, and the advisory dates its `xenvbd` head check to 14 December. | Fixed. The advisory says "(checked on 15 December 2026)", and `git ls-remote` today still shows `df4cd2c55715`. The audit page gives the time of today's check and names what moved since (section C, item 4). |
| CHOICE | One `sec:mid` advisory in folder `02`, nine `bug:low`, U33-F06 refuted, no prototypes published. | Agreed, unchanged. |

## B. Failed slots

| Slot | What came back | Outcome |
|---|---|---|
| openai/gpt-6.3-astra | Its routing sentence only (189 bytes), no critique | Counted as failed. |
| anthropic/claude-fable-5-2 | No answer file; the work folder holds only a `tmp` directory | Counted as failed. |

## C. Edits since round 8's inputs, with the facts checked today

Run 4 made item 5 at 09:50 UTC, so it was in round 9's inputs, which only Neon reviewed. Run 8 made items 1 and 3 between 12:19 and 13:02 UTC, together with the fixes for N1 to N4. This run made items 2 and 4 between 14:47 and 14:50 UTC. `r8-to-r10.diff` shows every changed line against round 8's text, and the raw outputs are in `facts-r10.txt`. Round 10 gets both as context.

1. Audit page, U33-F08b. The reason row no longer carries the revision details. A paragraph under the table says how the reach depends on the revision. Checked in a blobless clone of `arkenoi/qubes-win-idd-driver`. `packaging/dom0/qwt-ng` was added in `c0b5baed` on 11 December. At `ad7da1c68d90` and `f30bc100`, only the `office-install` and `office-activate` commands call `guest_run_ps`. The function runs its script through `guest_vmshell`, which calls `qvm-run` without `-u` at those revisions. The message of `3407b7c9` says that dom0's `qvm-run` then sends the qube's default user, and that the guest runs the command on the signed-in account's UAC-limited token. The commit adds `-u SYSTEM` when the helper runs in dom0. At `31fee03e` and at `3e0c0e6d`, `cmd_purge_rollback` calls `guest_run_ps` too.
2. Audit page, U33-F08b row of the findings table: "then the script runs from there as SYSTEM" became "then the script runs from there, as SYSTEM in some cases". At the audited revision the script ran as SYSTEM only when the helper ran in a qube (item 1). The paragraph under the next table says which cases.
3. Relay proof README, "Not tested": the unconditional "as SYSTEM" was replaced by a pointer to the audit notes page.
4. Audit page, head check. `git ls-remote` at 14:44 UTC: every head in the table is unchanged except two. `arkenoi/qubes-core-agent-windows` is now `d30839510beb`, one commit after `9d1d5982eb01`, and that commit changes only `src/relocate-dir/io.c`. The finder's coverage list names only `qrexec-agent`, `qrexec-wrapper` and `qube-fatal` for this fork. `arkenoi/qubes-win-idd-driver` is at `3e0c0e6d` (14:14 UTC). The 12 commits from `31fee03e` to it leave `guest/qubes-updates-relay.cs` and `packaging/dom0/qwt-ng` unchanged (`git diff --quiet`). The relay source has one hash at `4e65cd72`, `ad7da1c6` and `f30bc100`, and another at `31fee03e` and `3e0c0e6d`. `guest_run_ps` has the same hash at `ad7da1c6` and `f30bc100`.
5. Advisory, "Am I affected?": step 1 got its "none" branch, step 2 became a list of three outcomes, and the missing-file case points to Device Manager. These were the round-8 points B1 to B5, written in run 4 at 09:50 UTC and checked again in run 8.

## D. Base and size

The tracker clone moved from `2244aefa` to `497ba4f4`. No commit in between touches the 28 paths of this patch. `git diff --shortstat` against the base: 28 files changed, 4195 insertions, both before and after this run's edits, which replaced text within existing lines.
