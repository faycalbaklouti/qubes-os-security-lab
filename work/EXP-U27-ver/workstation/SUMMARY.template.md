# EXP-U27-ver: independent verification of EXP-U27's two findings

Verifier lane EXP-U27-ver, 14 Dec 2026, 03:38Z to @END@Z. It did not write the findings it checked. Every step ran on
`anthropic/claude-fable-5-2` (reasoning max); no step was declined and no fallback model ran. Nothing was posted on
GitHub, a mailing list or Matrix. A second model family did not review these verdicts.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof |
|---|---|---|---|---|---|
| 01: a temporary firewall rule (`expire=`) stays enforced after a suspend, past its end | **confirmed** | live, three arms (stock, patched RPM, stock again) on nested Qubes OS 4.3.2 labs (KSM on at L0), tcpdump in the qube upstream of the firewall qube; plus six unit-test arms | `[sec:low]` | new PR against QubesOS/qubes-core-admin `main` with the revised commit `d66a54e6` (replaces EXP-U27's `eda02065`). A verified security fix, so it does not wait for the pacing rule. Manifest `EXP-U27-expire-after-suspend-pr` | [README](@P1@) |
| 02: forwarding is enabled although `qubes-firewall` failed to start | **confirmed as a bug, not as a security fix**: no qube can cause the failure. Not new: one case of the open QubesOS/qubes-issues#2248, which EXP-U27's duplicate check missed | live, three arms (stock files, changed files, stock files again) in a nested Qubes OS 4.3.2 lab (KSM on at L0), tcpdump in the upstream qube; the files were installed into a template clone, the package was not rebuilt | `[bug:low]` | new PR against QubesOS/qubes-core-agent-linux `main` with the reworked commit `ad4c56c4` (replaces EXP-U27's `3380dd27`, `Requires=`), "Related to QubesOS/qubes-issues#2248". Not a security fix, so it waits under the pacing rule (seven of our PRs are open there without maintainer activity). Manifest `EXP-U27-ver-forwarding-waits-for-firewall-pr`; `EXP-U27-network-requires-firewall-pr` is withdrawn | [README](@P2@) |

## Finding 01

What is demonstrated, each with its file (paths relative to `finding-01/proof/`, the published folder):

@F1_POINTS@

Not demonstrated: anything on real hardware; the length of the window that remains after the fix on a normally
fast system; any effect of a wall-clock step (not tested here).

Threat-model placement (`judgement.md`): the Qubes documentation ("Data leaks") says the firewall fully protects
against unintentional leaks by non-malicious software. For a bounded time it does not, in the default setup (Qube
Settings offers the temporary rule, suspend is the lid-close path), while dom0 shows the rule as ended. It is not
QSB material: the same page says firewalling is not intended as a leak barrier against malicious software.

Duplicates (`dup-check.md`): none. QubesOS/qubes-core-admin#999 (ours, same timer, changes requested by marmarek
and answered) does not cover suspend: the new unit test fails on its head (`checks/build.log`, arm 4).

Patch review (`review-f1.md`): EXP-U27's patch called the private `Firewall._expire_rules()`. PR #999 turns that
method into a helper that no longer saves, so after both merged the hook would have done nothing while its mocked
test stayed green. The revised commit calls the public `Firewall.save()` and passes on `main`, v4.3.53 and #999's
head (`checks/build.log`, `checks/real-save-check.log`).

## Finding 02

What is demonstrated (paths relative to `finding-02/proof/`):

@F2_POINTS@

Not demonstrated: a way for a qube behind the net qube to cause the failure (there is none in the code path before
READY); a rebuilt package; a Debian template; failures other than the injected missing module.

Threat-model placement (`judgement.md`): no attacker. It is a fail-open on a service failure in the net qube's own
software, which the maintainers' design statement in QubesOS/qubes-issues#3269 and the open request #2248 say
should fail closed. EXP-U27 had also proposed `[bug:low]`.

Duplicates (`dup-check.md`): #2248 (open, `help wanted`, `security` label set by ben-grande in January) asks for
this. #11352 is about stop and restart, a different case.

Patch review (`review-f2.md`): `Requires=` also turns forwarding off on an intentional stop and does not bring it
back on start, and after a one-off start failure it leaves forwarding off until someone starts `qubes-network`
(shown live). The reworked commit refuses forwarding only while `qubes-firewall` is failed or waiting for its
automatic restart, and retries. A first rework that refused whenever the service was enabled but not active was
dropped after its live run: it also blocked a restart of `qubes-network` after a manual stop.

## For the orchestrator

- `ISSUE-FIX-CLAIMS.txt` line 39 claims QubesOS/qubes-issues#11352 for EXP-U27's finding 02. The reworked patch
  does not change what a stop or restart does, so it does not answer #11352. This lane did not edit the claims file.
- On #11352 a user asked on 14 Dec 05:12Z whether leaks can happen while sys-firewall starts up or shuts down.
  The runs here answer part of it: with a working service nothing forbidden passed during start-up or shutdown of
  the firewall qube (`finding-02/proof/logs/shutdown-and-boot-phases.txt`); with a failing start everything passes
  (finding 02); and a restart by hand lets a few probe rounds through (`finding-02/proof/all-runs.md`, repair
  column). No reply was posted.
- EXP-U27's `Requires=` patch also closed that restart window (their run 3f; `f2-requires-mkw` step 1 here: 0
  packets). The final patch leaves it alone; it stays the subject of #11352.
- Both planned PR texts and both final commits were written by this lane. Before posting they still need the Opus
  prose pass and the clarity judge, a line-by-line review of each commit by a reviewer who did not write it, a
  second-family review of kind and priority, and signed commits (the commits here are unsigned, author
  `faycalbaklouti`). Do not use the patches under `EXP-U27/finding-01/patch/` and `EXP-U27/finding-02/patch/`.
- Each fix went through a first form that was dropped after its own test: finding 01's hook used a `getattr` test
  that only hid a gap in the test helper's mock qube (final form: the two `isinstance` lines of the neighbouring
  loops, and a firewall for the mock); finding 02's first check also blocked a restart of `qubes-network` after a
  manual stop of the firewall. Both first forms and their runs are kept in the proofs and labelled as such.
- Suspend tests on e2e1: in the nested lab there, every qube went into an interrupt storm from the moment dom0
  asked it to suspend (about half of its CPU time in hardware interrupts, on every vCPU), the lab needed 55 to
  110 s to fall asleep, and after the wake-up `qubes.SuspendPost` timed out after 60 s for every qube. The lab on
  aws3 did not show this at 04:3xZ (5 s to fall asleep). Not investigated; it may matter to other lanes that test
  suspend there, and it is not known whether it can happen on real hardware. Data:
  `finding-01/proof/runs/final-patched-labB/` (`vcpu-snap.log`, `top-*.log`), `logs/labB-after-resume-host-cpu.txt`.
- `publish_proof.py` silently skips folders named `build` or `linux` and files ending in `.raw`. This lane's first
  publish lost its `build/` folder that way (renamed to `checks/`, republished). Other proofs whose README points
  into a `build/` folder may have the same gap.
- This lane's first publish attempt failed at the tracker gate (a full issue URL in a log file). The files it had
  staged in the tracker checkout were removed under the tracker lock (`tracker-clean.sh`); nothing else was touched.
- The publisher committed the proof folders to the tracker as `l2e <l2e@example.invalid>`, the identity set in the
  tracker checkout on the lab host.

## Labs

@LABS@

## Files in this lane dir

- `SUMMARY.md`, `STATUS`, `judgement.md`, `dup-check.md` (+ `dup-check-raw.json`), `review-f1.md`, `review-f2.md`.
- `finding-01/`: `proof/` (as published), `planned/` (PR title and body, tested paragraph), `patch/` (commit on
  `main`, the same commit on v4.3.53, git bundle).
- `finding-02/`: `proof/`, `planned/`, `patch/` (commit on `main`, git bundle), the README parts.
- `raw/`: everything copied from the labs before they were removed. `logs/`: package and source comparisons.
- Scripts at the top level: the analyzers and the two `assemble-*.sh` that build the proof folders from `raw/`.
