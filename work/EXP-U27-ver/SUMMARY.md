# EXP-U27-ver: independent verification of EXP-U27's two findings

Verifier lane EXP-U27-ver, 14 Dec 2026, 03:38Z to 08:37Z. It did not write the findings it checked. Every step ran on
`anthropic/claude-fable-5-2` (reasoning max); no step was declined and no fallback model ran. Nothing was posted on
GitHub, a mailing list or Matrix. A second model family did not review these verdicts.

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof |
|---|---|---|---|---|---|
| 01: a temporary firewall rule (`expire=`) stays enforced after a suspend, past its end | **confirmed** | live, three arms (stock, patched RPM, stock again) on nested Qubes OS 4.3.2 labs (KSM on at L0), tcpdump in the qube upstream of the firewall qube; plus six unit-test arms | `[sec:low]` | new PR against QubesOS/qubes-core-admin `main` with the revised commit `d66a54e6` (replaces EXP-U27's `eda02065`). A verified security fix, so it does not wait for the pacing rule. Manifest `EXP-U27-expire-after-suspend-pr` | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md) |
| 02: forwarding is enabled although `qubes-firewall` failed to start | **confirmed as a bug, not as a security fix**: no qube can cause the failure. Not new: one case of the open QubesOS/qubes-issues#2248, which EXP-U27's duplicate check missed | live, three arms (stock files, changed files, stock files again) in a nested Qubes OS 4.3.2 lab (KSM on at L0), tcpdump in the upstream qube; the files were installed into a template clone, the package was not rebuilt | `[bug:low]` | new PR against QubesOS/qubes-core-agent-linux `main` with the reworked commit `ad4c56c4` (replaces EXP-U27's `3380dd27`, `Requires=`), "Related to QubesOS/qubes-issues#2248". Not a security fix, so it waits under the pacing rule (seven of our PRs are open there without maintainer activity). Manifest `EXP-U27-ver-forwarding-waits-for-firewall-pr`; `EXP-U27-network-requires-firewall-pr` is withdrawn | [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md) |

## Finding 01

What is demonstrated, each with its file (paths relative to `finding-01/proof/`, the published folder):

- Stock `qubes-core-dom0` 4.3.53-1: after 237.6 s asleep, rule A (192.1 s left when the system went to sleep) stayed in
  the firewall qube's QubesDB until 191.4 s after the wake-up, while `qvm-firewall list` stopped showing it 0.7 s
  after the wake-up (`runs/baseline-stock-labA/summary.txt`, `qdbwatch.log`, `fwlistwatch.log`, `tick.log`).
- In that time 1829 UDP packets and 366 TCP SYNs that only rule A allowed reached the upstream qube
  (`runs/baseline-stock-labA/arrivals.log`, counted in `summary.txt`). That lab's capture file could not be saved
  (`pcap-check.txt` there); every lab B run has its capture, and each agrees with its packet log (`pcap-check.txt`).
- Patched package 4.3.53-3.u27v (v4.3.53 plus the final commit `d66a54e6`): the rule left QubesDB 0.9 s after the
  wake-up, and rule B, whose end was still ahead, stayed valid and ended on time (`runs/final-patched-labB/`).
- Stock package installed again after it (`rpm -K` signatures OK, `rpm -V` clean, `logs/package-swaps.txt`): the rule
  stayed in QubesDB for 187.1 s after the wake-up, the 187.4 s it had left, with no workaround run; 417 UDP packets
  and 83 SYNs that only rule A allowed arrived after its end (`runs/final-reverted-stock-labB/`).
- Three earlier runs with a first form of the commit (`0160c2c9`, package 4.3.53-2.u27v, same two calls): 1.0 s,
  0.8 s and 0.9 s; stock again after it: the rule stayed until the workaround `qvm-firewall --reload` 101.6 s after
  the wake-up (`README.md`, section "Earlier runs").
- What the fix leaves: 17 UDP packets and 4 SYNs still arrived, the last one 25.6 s after the wake-up, until the
  just-resumed firewall qube had applied the update (`runs/final-patched-labB/summary.txt`, `nftwatch.log`). Lab B's
  qubes come back from a suspend slowly (about half of their CPU time in hardware interrupts from the suspend
  request on, `qubes.SuspendPost timed out after 60 seconds` in qubesd's journal; `README.md`, section "What the fix
  does not remove"), so these seconds are specific to that lab. EXP-U27 measured 2.4 s for the same step in its lab;
  that figure was not re-measured here.
- Must keep working: rules without a suspend end on time (`runs/plain-patched-labB/`); the permanent rules hold after
  the resume; a qube with an unparsable `firewall.xml` only logs a warning (`journal-qubesd-firewall.txt`); a client
  with 82 rules, whose QubesDB update exceeds the vchan ring while the firewall qube is suspended, resumes normally
  (`runs/patched-long-rule-list-labB/`).
- Unit level: the new test fails on unmodified `main` and on #999's head, and passes with the fix on `main`, v4.3.53
  and #999's head (`checks/build.log`); black and pylint are clean (`checks/lint.log`).
- Current `main`: not run live. The timer code and `SuspendPost` are the same text in v4.3.53 and `main` e4f81ba1
  (`logs/firewall-timer-identity.txt`), and the unit test fails on unmodified `main`.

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

- Stock files, `qubes-firewall` failing on every start: every forbidden packet passes for the whole window, in two
  runs in lab B (516 / 516 / 104 in 65.4 s and 426 / 426 / 85 in 47.8 s; UDP .77 / UDP .78 / TCP SYN) and two in a
  second lab (419 / 419 / 84 and 421 / 421 / 84); `ip_forward` is 1 and the `qubes-firewall` tables are missing
  (`README.md` tables, `runs/f2-stock-always-*/fw-state-plus40.txt`).
- Changed files (final commit `ad4c56c4`): no packet, forbidden or allowed, in two runs (44.9 s and 45.8 s);
  `ip_forward` 0; the journal says `qubes-firewall has failed, not enabling IP forwarding` (`runs/f2-final-always*/`).
- Stock files written back after it: 417 / 417 / 83 in 45.9 s (`runs/f2-reverted2-always/`).
- One-off failure: stock lets 4 / 4 / 1 packets through before systemd's restart; with the change none pass and
  forwarding comes up by itself (`runs/f2-stock-once/`, `runs/f2-final-once/`, journal excerpt in `README.md`).
- Must keep working, changed files next to the same steps on stock files: normal boot, restart, reload, `kill -9`,
  rule change, stop and start by hand, restart of `qubes-network` after a manual stop, service turned off
  (`README.md`, section "Must keep working"; runs `f2-final-*` and `f2-stock-*`).
- Every run's capture file agrees with its packet log (`logs/pcap-checks.txt`, 29 runs).
- No qube can cause the failed start: before READY the daemon only creates its tables and runs local scripts
  (`logs/firewall-start-order.txt`).
- Nothing forbidden passed while the firewall qube shut down or booted normally, in any run
  (`logs/shutdown-and-boot-phases.txt`).
- Current `main`: the two files and `qubesagent/firewall.py` are byte-identical between v4.3.48 (the tested package)
  and `main` 573c5c05 (`logs/source-identity.log`, `logs/firewall-start-order.txt`).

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
  column). No reply was posted. At the orchestrator's request the reply is queued as judge-queue item
  `EXP-U27-11352-link` (`planned/11352-reply.md`; its numbers are in `logs/startup-shutdown-counts.txt`).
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

Five private nested labs were used; all are removed, and so are this lane's work directories on the three hosts.

| Lab | Host | Used for | Removed (UTC) | Log |
|---|---|---|---|---|
| `u27v` | aws4 | first lab, given up before any run (host load 81) | 04:15 | `raw/aws4-final/logs/remove-lab-aws4.log` |
| `u27v` (lab A) | aws3 | finding-01 baseline run | 04:55 (host load 94) | `raw/aws3-final/logs/remove-lab-u27v-aws3.log` |
| `u27w` | aws3 | no run | 05:12 | `raw/aws3-final/logs/remove-lab-u27w-aws3.log` |
| `u27w` (lab C) | aws4 | three finding-02 stock runs | 06:14 (host load 106) | `raw/aws4-final/logs/remove-lab-u27w-aws4.log` |
| `lab-u27v` (lab B) | e2e1 | every other run | 08:30 | `raw/e2e1-final/logs/remove-lab-u27v-e2e1.log` |

Work directories: `logs/cleanup-aws3.log`, `logs/cleanup-aws4.log`, `logs/cleanup-e2e1.log`. The shared base image and
scripts on the hosts were only read. Throwaway clones and a throwaway Python environment in the lane dir were
removed after use (`logs/lint-f1.log`, `logs/open-pr-merge-check.log`).

## Files in this lane dir

- `SUMMARY.md`, `STATUS`, `judgement.md`, `dup-check.md` (+ `dup-check-raw.json`), `review-f1.md`, `review-f2.md`.
- `finding-01/`: `proof/` (as published), `planned/` (PR title and body, tested paragraph), `patch/` (commit on
  `main`, the same commit on v4.3.53, git bundle).
- `finding-02/`: `proof/`, `planned/`, `patch/` (commit on `main`, git bundle), the README parts.
- `finding-01/patch-first-form/` and `finding-02/patch-stricter-variant/`: the first forms of the two commits, kept
  for the record. `f2/`: the file sets that were installed in the template (stock, final, the two alternatives).
- `manifests/`: what this lane wrote into the judge queue. `manifests-before/`: EXP-U27's two manifests as they were.
- `raw/`: everything copied from the labs before they were removed (`*-final` are the complete last copies).
  `logs/`: package and source comparisons, lint, merge checks, clean-up logs.
- Scripts at the top level: the analyzers and the two `assemble-*.sh` that build the proof folders from `raw/`.
  `workstation/`: the driver scripts as they were on the orchestrating workstation.
