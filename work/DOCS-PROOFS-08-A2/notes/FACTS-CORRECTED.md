## Facts corrected or added, with sources

| Page | Correction | Source |
|---|---|---|
| 11377-11378 | patch 01 went out as QubesOS/qubes-core-qrexec#261, closed without merging on 16 Dec 2026 after a live run showed a mixed-version problem | `JUDGE-QUEUE/done/RESUBMIT-V3-core-qrexec-2-PR-261.md` and its posted comment; `proofs/QubesOS__qubes-core-qrexec__261-v3/README.md` |
| 11377-11378 | patch 02 went out as #262, open, revised on 16 Dec to check rules with the policy parser | GITHUB-SNAPSHOT (head `683dcd65`), `proofs/QubesOS__qubes-core-qrexec__262-v3/README.md` |
| 11377-11378 | sections 3 and 4 of the log are titled "Pre-Fix FAIL -> Post-Fix PASS" but log only the pre-fix arm; the new tests pass inside the full-suite runs (406 and 405 passed) | `01-02-qrexec-fc41.log` lines 1363, 1532, 1850, 1892, 2029, 2142, 2530 |
| 11377-11378 | the policy test failed on `main` only because `/run/qubes/policy.d` was missing | `01-02-qrexec-fc41.log` line 1526; the 11378 page said so already |
| 11378 | the revised #262 leaves the file mode as it is, so the mode rows apply only to head `b63afa9a` | `262-v3/README.md` line 78; the snapshot diff of #262 has no mode change |
| 11379 | #11379 was closed as completed on 16 Dec 2026 (11:15:38Z, by our account) after marmarek's revert `9d4e53d` of 15 Dec removed the faulty cache lookup; #65 now brings the lookup back with the backend fixed | `done/RESUBMIT-V3-app-linux-usb-proxy-PR-65-issue.md`; GitHub API; upstream clone (`9d4e53d7`, 15 Dec 03:50 +0100) |
| 11380-11381 | with both fixes one test still fails, `test_frontend_shutdown_clears_attached_webcam_cache` | `f3-f4-tests.txt` lines 1-3 |
| 11383 | the tests belong to the earlier, wider #545 (scrypt and qubes.xml bounds, the archive exit code, the missing-volume check); on 16 Dec #545 was narrowed to #11402 and no longer has the #11383 check | `proofs/QubesOS__qubes-core-admin-client__545-rework/README.md`; lab `RESUBMIT-V3-core-admin-client-2/PR-545/TRACKER-NOTE.md` |
| 11383 | the four volume-check tests fail on the base with `TypeError`/`AttributeError` because they call the interface the fix adds, so the base run doesn't show base behaviour | `v2-regression-base.log` lines 170, 210, 248, 255 |
| 11383, 11384 | "trace 66" is now a link to `traces/66-baremetal-open-prs-live-verify-2026-12-12.txt`, part 6 and part 1 of its run report | the trace's own headings |
| 11384 | #366 now also escapes device descriptions in notifications | `proofs/QubesOS__qubes-desktop-linux-manager__366-r4/README.md`; snapshot commits |
| 11385 | fixed by QubesOS/qubes-builder-rpm#161, merged 2026-12-14T12:45:03Z; marmarek closed #11385 as completed at the same second | GitHub API; `docs/submissions.md` |
| 11385 | in the template the repository is disabled by an override | `f5-override-effective.txt`, `f5-official-...txt` |
| 11386-11388 | the harness label "FIREWALL FAIL-OPEN" was wrong: the later live run showed the stock template fails closed | `proofs/QubesOS__qubes-issues__11387/README.md` (base text) |
| 11386-11388 | part 4 of `a2-rerun.log` covers qubes-vmm-xen-stubdom-legacy, which none of the three issues is about | `a2-rerun.log` |
| 11387 | #41 changes only `eclass/qubes.eclass` since 16 Dec (head `8e8fd610`), so its current version no longer touches the ebuild runs of the page | snapshot diff of QubesOS/qubes-gentoo#41 |
| 11387 | the base page listed `build/` and `build/template-ebuild-vs-pr.diff`, which are not in the proof folder; a copy of the build script and the diff is in `work/QI-fix/proof/QubesOS__qubes-issues__11387/build/`; the emerge logs of the build and the PR ebuild as built aren't published; `bare-metal-env.txt` is under `live/` | `git ls-files` of the tracker |
| 11389-11390 | v1 of the builderv2 fix broke re-signing a signed buildinfo (rc=1), v2 fixed it | `builderv2-checks.log`, `builderv2-checks-v2.log` |
| 11389-11390, 101 | the revision of #101 of 16 Dec keeps the upstream result for an empty field, so `!` for an empty field applies only to head `400dd3cb` | `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md` line 11 |
| 11391 | fixed by commit `4a983213` of Frédéric Pierret ("Supersedes QubesOS/qubes-builderv2#273", "Closes QubesOS/qubes-issues#11391"), merged by Marek through #275 (merge `6a831c21`); marmarek closed #11391 at 2026-12-16T14:54:59Z, and #273 was closed unmerged at 14:55:55Z | upstream clone `/srv/qubes-lab/repos/qubes-builderv2`; GitHub API; `held/SEC-KIND-XFAM-QubesOS-qubes-builderv2-273.md` |
| 11391 | with the fix the make target fails, and the downloaded RPM is still listed in the cache directory | `postfix.log` lines 64-68 |
| 11392 | the tested fix also changed two error paths (net qube, stale policy rule); the revised #102 changes one argument only | `pre-qubes.log`, `post-qubes.log`, `test_qvm_create_windows_qube.sh`; `proofs/QubesOS__qvm-create-windows-qube__102-revision/README.md` |
| 3437 | the record backs our comment of 13 Dec 2026 (id 7664436710); andrewdavidwong then labelled the issue `affects-4.3` (2026-12-13T15:17:56Z); no reply since | `done/IF10-3437-comment.md`; GitHub API (comments, events) |
| btrfs | "Nothing was posted upstream by this check" was stale: it became QubesOS/qubes-issues#11413 on 14 Dec 2026, whose body links this page | `done/EXP-U25-btrfs-devices-file.md`; snapshot body of #11413 |
| btrfs | QubesOS/qubes-anaconda-addon#31 by jayeshv18, opened 16 Dec 2026, open, proposes the installer fix; not built or tested here | GitHub API; the #11413 body |
| linux-utils 156 | open at head `11ba3658`, tree `04cb1399`, the tested tree; labelled Low priority | GitHub API (commit), `docs/submissions.md` |
| 484 | revised on 16 Dec into three commits; the revised record runs the size limit live (300000-byte copy refused) | snapshot commits; `proofs/QubesOS__qubes-manager__484-v3/README.md` |
| fw-apply-ok | `main` at `a12e503` (16 Dec) has no change to `qubesmanager/firewall.py` since 55a87fe | upstream clone |
| 10433 | merged as #486 at 2026-12-16T20:55:37Z; marmarek closed #10433 as completed at 20:55:39Z; the two merged commits have the tested tree `41c8d2aa` | GitHub API; upstream clone; `486-v3/README.md` |
| 10996 | merged as #485 at 2026-12-16T20:55:38Z; marmarek closed #10996 at 20:55:39Z; tree `8c730e3f` | GitHub API; upstream clone; `485-v3/README.md` |
| 5554 | the commit went out as QubesOS/qubes-manager#487 on 14 Dec 2026; marmarta closed it unmerged on 15 Dec (16:11:43Z) and asked for the description and the code comment to be rewritten; still closed | `done/EXP-U14-VER-R2-qm-strict-reset-5554.md`; GitHub API (events, comment) |
| 5554 | a later live check found that with the commit a device that replaces another at the same port inherits its choice; the page names this as not covered and says the log isn't published | `work/RESUBMIT-V3-manager/PR-487/FACTS.md`, `HOLD.md` |
| 5554, search | the strict-reset and search code is unchanged on `main` at `a12e503`; the only change to `settings.py` since 55a87fe is the #485 fix in `clear_threads()` | upstream clone (`git diff 55a87fe origin/main`) |
| 9279 | "Patch commit (unsigned, ready to sign)" was stale: it went out as QubesOS/qubes-mgmt-salt-dom0-qvm#43 on 13 Dec 2026 ("Related to" #9279), revised on 16 Dec | `done/EXP-U17-ver-04-qubes-mgmt-salt-dom0-qvm-9279.md`; snapshot head `3090163f` |
| 9279 | both packages print `Result: None` and `Succeeded: 1 (unchanged=1, changed=1)` with the same predicted change; the base's `Result: None (unchanged=1)` merged two lines, and its stock column read as if the stock run showed no diff | `before-stock-4.3.8-1.txt`, `after-patched-4.3.8-3.u17.txt` |
| dvm-appmenus | the base said "render tests in Fedora 41 container", but `before-render.txt` shows pytest 9.2.0 with Python 3.12.3 in a host venv; the `group.info` output is not in the folder; the stock one-member value comes from reading the template | `before-render.txt`, folder listing |
| sys-gui-gpu | "Patch commit (unsigned, ready to sign)" was stale: the patch was held on 13 Dec and not sent (no security impact shown, a policy consistency change, no user report) | `held/EXP-U17-rev-03-sys-gui-gpu.md`, `held/EXP-U17-ver-03-sys-gui-gpu.md`; marmarek on #11367 (comment 7616750196, GitHub API) |
| sys-gui-gpu | the base table said the stock package allowed `sys-gui-gpu` as an answer, but the stock log doesn't evaluate that answer | `before-stock-4.3.19-1.txt` |

## What I couldn't verify

- 5554: the live log behind the same-port replacement limit (`2a-pr-head.log` of an earlier lane) is not published; the page cites the public fact sheet and says so.
- 11380-11381: what `test_frontend_shutdown_clears_attached_webcam_cache` covers beyond its name; the page says "by its name".
- 11392: what the repository labelled `Arkenoi` in `upstream-signature-checks.log` is; the page quotes the label.
- 11389-11390: whether v2 of the pillar fix equals the first head of #101; the page doesn't claim it.
- dvm-appmenus: the `group.info` output of the live check; it is not in the folder, and the page says so.
- The test model of the 22 pages without a models section; their closing sentence says "AI agents" rather than naming one.
