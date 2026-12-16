# qubes-mgmt-salt-dom0-virtual-machines#101: quote the password hash in the sys-gui pillars

PR: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101, revision of 16 Dec 2026
(commit `f5009650`, tree `56868d63bfa399f3ec548cd4703a78cbbd638eb1`, base `main` at `e0836d54`).
Issue: https://github.com/QubesOS/qubes-issues/issues/11389

Enable the sys-gui-vnc and sys-gui-gpu pillar tops in dom0. If the first user in the `qubes` group then has the
password field `!!`, `!$6$...` or `*`, Salt can't render either pillar. A state
that has nothing to do with sys-gui (`qvm.default-guivm`, in test mode) then fails with exit status 1.
With the quoted value from this PR, all five tested fields render as the same string and the state run
succeeds. A normal hash and an empty field give the same result as before.

| Password field | stock 4.3.19 and base `e0836d54` | PR build |
|---|---|---|
| `$6$rv3salt$...` (test hash) | the hash, state exit 0 | the hash, state exit 0 |
| `!!` | `Pillar render error`, state exit 1 | `!!`, state exit 0 |
| `!$6$rv3salt$...` | `Pillar render error`, state exit 1 | `!$6$rv3salt$...`, state exit 0 |
| `*` | `Pillar render error`, state exit 1 | `*`, state exit 0 |
| empty | `$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11`, state exit 0 | the same |

## How it was run

- Where: dom0 of a bare-metal Qubes OS 4.3.2 install with Salt 3007.15, 16 Dec 2026 05:40 to 05:42 UTC.
- Packages: three arms, each installed with `rpm -U` in dom0.
  1. The signed stock `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41` as installed.
  2. `4.4.0-1.rv3pr101` built from the PR tree.
  3. `4.4.0-1.rv3base` built from its base `e0836d54`, which is the fix reverted.

  After the run the signed stock RPM was reinstalled, `rpm -K` showed `digests signatures OK`, `rpm -V`
  was clean, and the pillar tops were back to `qvm.top` only.
- Build: `build-in-container.sh` prepares the sources the way the qubes-builderv2 salt source plugin
  does (`yaml-dumper` writes `Makefile.vars`, then `Makefile.install` and `generate-spec`), then runs
  `rpmbuild` in `fedora:41`. `rpms.txt` has the sha256 of each RPM and the `password-hash:` lines from
  each payload. The PR build was made from commit `00c910a5`, which has the same tree as `f5009650`:
  only the commit message was reworded after the run.
- Isolation: the real `/etc/shadow` was never read. Each case ran in a private mount namespace
  (`unshare -m`) with a test file bound over `/etc/shadow`, holding only a test value for the first `qubes`
  member. The test hash is `openssl passwd -6 -salt rv3salt rv3-test-pw`.
- Commands per case: `qubesctl pillar.get qvm:sys-gui-vnc-vm:password-hash`, the same for
  `qvm:sys-gui-gpu-vm`, and `qubesctl state.sls qvm.default-guivm test=True`.

## Not tested

The pillar built for a GUI qube itself (what `qubesctl --targets` sends to it) was not part of this run,
and no real `sys-gui-vnc` or `sys-gui-gpu` qube was created. The fix changes only how dom0 renders these two
pillar files.

## Files

- `e2e-pr101.log`: the full run, with the three arms and the restore.
- `e2e-pr101.sh`: the script that produced the log.
- `build-in-container.sh`: the RPM build.
- `rpms.txt`: the RPM hashes and their `password-hash:` lines.
- `final.diff`: the PR diff.

Written with AI assistance: AI models built the packages, ran the test in dom0 of a Qubes OS 4.3.2 test install and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 -->
## Models used for each step of QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: found in the 9-12 Dec expansion passes, no record ties it to a session) |
| verification | Claude Opus 5.5 (earlier live render run, lane L2-e2e-gui, 12 Dec); this revision: RPMs built with rpmbuild in a fedora:41 container and the end-to-end run in dom0 of bare-metal Qubes OS 4.3.2, both by Claude Opus 5.5 (this lane, 16 Dec) |
| code | Claude Opus 5.5 wrote every line of the new commit in this lane (16 Dec, edit calls in /srv/lanes/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines/out.jsonl); the earlier commit 400dd3cb was partly written by Claude Opus 5.5 (attribution: 3 of 5 added lines) and is replaced |
| review | earlier reviews: Claude Fable 5.2 (C1-review-fable), Gemini 4 Carbon (C2-review-carbon), Claude Opus 5.5 (judge JQ4-L2b), per RESUBMIT-ATTRIB/attribution.json, COUNCIL round 1 (plan, 16 Dec): GPT 6.3 Astra, 4 blocking points, all accepted (RPM build and installed-package test, state.sls check, Fixes order, one fold per run), COUNCIL round 2 (removal-only shape round on tree 56868d63, 16 Dec): GPT 6.3 Astra, ship, COUNCIL round 3 (prose, cut-only with reader test, 16 Dec): GPT 6.3 Astra, clean, 6 cuts taken, COUNCIL round 4 (prose, cut-only with reader test, 16 Dec, granted by the orchestrator decision of 10:16Z): GPT 6.3 Astra, clean, 5 cuts taken |
| text | PR description by Claude Opus 5.5 through prose_writer.py (clean context); wording cuts by GPT 6.3 Astra (council rounds 3 and 4, removal and shortening only); fact sheet, commit message, plan, title and the disclosure sentence by Claude Opus 5.5 in this lane ("built and" cut from the disclosure on 16 Dec by Claude Opus 5.5, as the orchestrator decided); earlier body (replaced) by Gemini 4 Neon and Claude Opus 5.5 |
| kind judgement | [bug:low] kept by Claude Opus 5.5 in this lane; same tag as QubesOS/qubes-issues#11389 (P: minor set by the maintainers; SEC-KIND-SWEEP-20261214 kept bug:low) |
<!-- /models: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 -->
