# ADV20-REMOTEVM: advisory 20 tested live

13 December 2026. Status: done. One security claim is confirmed and fixed. The other findings are real bugs with no security impact shown and stay in the tracker. Nothing was posted upstream by this lane. One `new-pr` item is in the judge queue.

Paths are relative to this lane dir unless they start with `/` or `https`.

## Verdicts

| Finding | Verdict | Who, which setup, which boundary | Evidence |
|---|---|---|---|
| H02-01 part A: the relay qube is told to reach the qube the caller named, not the one the policy resolved | Confirmed live. Security claim holds, proposed `[sec:low]` | A compromised qube that may reach a RemoteVM through an `ask` rule or `allow target=`. Opt-in RemoteVM setups where one relay serves several RemoteVMs and the other system accepts the caller for more than one. The choice made in dom0 (prompt or `target=`) does not decide which remote qube gets the call | `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/` (one system and two systems), `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/three-arm-sequence/`, `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt` |
| H02-01 part B: a dom0 service called for a RemoteVM sees the relay as the source | Confirmed live as a bug. Downgraded, `[bug:low]` | No attacker gains anything: the relay already speaks for its RemoteVMs. The one stock dom0 service that checks its caller by name (`qubes.ReceiveUpdates`) only matters if the relay is also the UpdateVM, and then the caller gets what the UpdateVM has | `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/remotevm-cases-official.txt` (B1, B2), `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-impact.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/part-b-updatevm.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dom0-qrexec-log-for-relay.tail.txt` |
| H02-03: `@dispvm:<template>` and `@dispvm:@tag:<tag>` in the source column never match | Confirmed live. Downgraded, `[bug:low]` | Only the author of a custom rule is misled; no shipped policy uses these tokens as a source. User report QubesOS/qubes-issues#11017 exists; the maintainers answered that the fix is a warning | `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt` |
| H02-04 (a): a deny for `@dispvm:uuid:<uuid>` does not stop a call to `@dispvm` | Confirmed live. Downgraded, `[bug:low]` | Needs a hand-written deny rule in a form no tool produces | `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt` |
| H02-04 (b): the ask prompt offers a target a deny rule above excludes | Confirmed live for the default disposable template and for `dom0`; refuted for a deny of `@dispvm`. Downgraded, `[bug:low]` | The calling qube cannot choose the denied target; the user must pick it in dom0. The disposable-template shape is already covered by another contributor's open PR QubesOS/qubes-core-qrexec#250 | `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/dispvm-token-cases.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dispvm-template.txt`, `proof/advisory-20-remotevm-dispvm-live-verdicts/logs/ask-offers-denied-dom0.txt`, two screenshots |

The full verdict text is `verdicts.md` (same text as the published page). Machine-readable: `findings.json`.

H02-02 (GuiVM prompt) was closed upstream as intended behaviour (QubesOS/qubes-issues#11367, PR qubes-core-qrexec#260). It was read first and not tested or raised again.

## The confirmed claim

Live on official `qubes-core-qrexec-4.3.15-1.fc41`: `a20-work` runs `qvm-copy-to-vm a20-vault-remote <file>`, the stock `qubes.Filecopy ... ask` rule opens the dom0 prompt, `a20-drop-remote` is entered, dom0 logs "allowed to a20-drop-remote", the relay is called with `test.Relay+a20-vault-remote+qubes.Filecopy+`, and the file lands in `a20-vault` (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/arm1-stock-G1-filecopy-named-remotevm.txt`). The same happens across two Qubes OS systems with the documented `qubesair.SSHProxy` script (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/arm1-stock-G3-filecopy-two-systems.txt` and `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/arm1-stock-G3-filecopy-two-systems.b.txt`) and with `allow target=` (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/remotevm-cases.txt`, `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/two-systems-cases.txt`). With no target named the call fails, which is the maintainer's own open report QubesOS/qubes-issues#10914 (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/arm1-stock-G2-filecopy-default-target.txt`).

Limits, all seen live in `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt` and `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/two-systems-cases.txt`: an explicit deny for the named RemoteVM still denies; a RemoteVM behind another relay, or a local qube, is not reachable with the documented script; the other system's policy still applies.

Why `sec` and why `low`: the break was shown end to end, a compromised qube is a normal Qubes attacker, and the dom0 prompt is the only human check because `ask` does not work for remote callers on the receiving system (QubesOS/qubes-issues#10913). It is low because RemoteVM is opt-in, still has open functional bugs, and the other system must accept the caller for several qubes. The priority judge decides.

## Fix

Commit `96ed05148b42072ef10149eb2f5e29e8a523aab0` on upstream `main` `af105736920a` (tree `750bede58f66cdd538d2f75e1253fad1f9c75e03`), unsigned, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Two lines in `qrexec/policy/parser.py` (`AllowResolution.execute()`, RemoteVM branch: use the resolved target by name) and three tests in `qrexec/tests/policy/parser.py`.

- `patches/remotevm-transport-target-main.patch` and `.bundle`: the commit.
- `patches/remotevm-transport-target-r43.patch`: the same change on `v4.3.15`, used for the live runs.
- `patches/remotevm-dom0-policy-source-main.patch`: part B, tracker only.
- `src/qubes-core-qrexec`: the clone with branches `fix/remotevm-transport-target`, `fix/remotevm-transport-target-r43`, `tracker/remotevm-dom0-policy-source`.

## Proof

Published: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7448a987bf3890069d0b0b68d721b60727954cf4/proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md (local copy: `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/`).

| Arm | dom0 packages | Regression test | File copy with `a20-drop-remote` entered in the prompt |
|---|---|---|---|
| 1 | official 4.3.15-1.fc41 | FAIL (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/three-arm-sequence/1-official-regression-test.txt`) | lands in `a20-vault` |
| 2 | 4.3.15 built with the fix (RPMs) | PASS (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/three-arm-sequence/2-fixed-regression-test.txt`) | lands in `a20-drop` |
| 3 | official packages installed again, `rpm -V` clean | FAIL (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/three-arm-sequence/3-official-again-regression-test.txt`) | lands in `a20-vault` |

- The three arms were repeated from scratch on the second system with the rerun kit: `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/rerun-kit-on-second-system/`.
- Control: 4.3.15 rebuilt without the fix behaves like the official package: `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1b-stock-rebuild/`.
- Must-keep-working list, 13 items, same results before and after: `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/README.md`, `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm1-stock/must-keep-working.txt`, `proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/arm2-fixed/must-keep-working.txt`, and the `G4` prompt logs.
- Unit tests: `./run-tests` in Fedora 41, 404 passed on `main` and 407 with the fix; the three new tests fail, pass, fail across the three arms; black and pylint clean (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/unit/`).
- Packages were current: `qubes-dom0-update --check-only` with security-testing listed only a newer kernel (`proof/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/environment/`). KSM was on at the lab host.
- Not covered: a 4.4 system (unit tests only on `main`), two machines on a real network, Debian relay qubes, a GuiVM other than dom0.

Live verdicts for the other findings: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7448a987bf3890069d0b0b68d721b60727954cf4/proofs/advisory-20-remotevm-dispvm-live-verdicts/README.md (local copy: `proof/advisory-20-remotevm-dispvm-live-verdicts/`).

## Judge queue

`/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ADV20-REMOTEVM-10914-pr.json`, kind `new-pr`, no `not_before` (security item). Issue QubesOS/qubes-issues#10914 already covers it, so there is no `new-issue`. Planned texts: `planned/pr-title.txt`, `planned/pr-body.md` (visible part 27 lines, five folded trace blocks, 24,665 characters), `planned/tested-paragraph.md`. The issue is claimed in `ISSUE-FIX-CLAIMS.txt`.

## Still open

1. For the judge: the prose pass and the independent clarity judgement (this lane could not start subagents), the priority call, the baseline rerun with `rerun-kit/` before reading the patch, signing, and posting.
2. Advisory 20 page: proposed edits are in `tracker-proposed/advisory-20-update.md` for the orchestrator. The earlier combined patches for this advisory should not be sent; the reasons are in that file.
3. H02-03: a small warn-on-load change for QubesOS/qubes-issues#11017, the fix the maintainers chose, was not written and the issue was not claimed. It is a non-security item for a repository with five of our PRs waiting, so spacing applies.
4. Part B, H02-04 (a) and the `dom0` prompt shape stay in the tracker; nobody reported them.

## Lab and cleanup

Two private nested Qubes OS 4.3.2 labs on the lab host (`adv20a`, `adv20b`) and a build area on the build host. All destroyed and removed, other labs untouched: `logs/cleanup.txt`. During the work, two publish attempts were refused by the tracker's index gate (links to issues we did not open, a link to a folder not yet published, a directory name the publish tool skips); the staged files were removed under the tracker lock each time and the checkout was clean before the next attempt.

## Model

All parts of this lane ran on `anthropic/claude-fable-5-2`. Five turns hit a provider transport timeout and were retried on the same model. No turn was declined, and no other model was used.

## Files

| Path | Content |
|---|---|
| `SUMMARY.md`, `STATUS`, `verdicts.md`, `findings.json` | this report |
| `proof/` | the two published folders |
| `planned/`, `patches/` | PR texts and patches |
| `tracker-proposed/` | proposed advisory edits |
| `raw/` | everything collected from the labs and the build host, including early exploratory runs |
| `scripts/` | every script used |
| `src/` | upstream clone with the fix branches |
| `logs/` | lane log and cleanup record |
