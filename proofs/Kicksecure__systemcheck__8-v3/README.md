# systemcheck: remove unused sudoers rules for boot logs and anondate

Evidence for [Kicksecure/systemcheck#8](https://github.com/Kicksecure/systemcheck/pull/8), which fixes [Kicksecure/systemcheck#7](https://github.com/Kicksecure/systemcheck/issues/7).

The PR deletes five `NOPASSWD` rules for `user` from `etc/sudoers.d/systemcheck`: `journalctl --boot --no-pager`, `journalctl --boot --no-pager --priority=0..4`, `apparmor-info --boot`, `dmesg ""` and `/usr/sbin/anondate` with any arguments. systemcheck reads these logs through privleap's log-checker now and runs `anondate` through fixed-argument privleap actions.

## What was built and where it ran

| | |
|---|---|
| Base | master `53be64f2657bc055d1c730dafa3f8c9b56f6536e` |
| PR branch | `fix/remove-legacy-log-sudoers-rules`, git tree `bac8eb6d9de9b793d3ccaec8434f37cc68df1d4b` |
| Lab | Qubes OS 4.3.2 nested in KVM (Xen 4.19.6), `whonix-workstation-18` qube, Debian 13.5 |
| Packages | systemcheck `3:53.4-1` .deb built from each revision, `sudo` `1.9.16p2-3+deb13u2`, `privleap` `3:7.2-1` |
| KSM | on at the outer KVM host; functional checks only, no timing or memory numbers |

The end-to-end run (13 Dec) built the earlier PR head `e56b3410`. The PR now has one rewritten commit with a new message and the same git tree `bac8eb6d`, so the built package is the same. The logs' header still names `e56b3410`. The installed `/etc/sudoers.d/systemcheck` had SHA-256 `4bf3ef851b60c7a56c37fd53a2fe9ec222a7779da385bc0089e90064ed6fb445`, which is the file on the PR branch.

## Who is affected

On a default Qubes-Whonix 18 install, `user-sysmaint-split` sets `/usr/bin/sudo` to `4750 root:sysmaint`, so `user` can't run sudo at all: `permission denied`, exit 126, on both builds. The rules matter only where `user` can execute sudo. For the test, `/usr/bin/sudo` was set to `4755` and restored afterwards.

## Results

Run as `user` with `sudo -n`:

| Command | master `53be64f2` | PR branch |
|---|---|---|
| `journalctl --boot --no-pager` | ran as root, exit 0, printed the boot journal | `sudo: a password is required` |
| `journalctl --boot --no-pager --priority=0..4` | ran as root, exit 0 | `sudo: a password is required` |
| `apparmor-info --boot` | ran as root, printed audit lines, then exited 1 on its own | `sudo: a password is required` |
| `anondate --has-consensus` | ran as root, exited 4 (no Tor consensus in this qube) | `sudo: a password is required` |
| `dmesg ""` | `sudo: a password is required` (see below) | `sudo: a password is required` |
| `systemctl --no-pager --no-block status whonix-firewall` (kept rule) | exit 0 | exit 0 |

The `dmesg` rule allows `dmesg` with no arguments only. The test passed an empty-string argument, so the rule wasn't exercised on either build. `sudo -l -U user` lists `(root) NOPASSWD: /usr/bin/dmesg ""` on master and not on the PR branch.

`visudo -c` parses every file in `/etc/sudoers.d` on both builds.

Decisive lines from [`logs/before-base.log`](logs/before-base.log) and [`logs/after-head.log`](logs/after-head.log):

```text
# master 53be64f2
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=0 | first_line: Dec 13 00:28:01 host kernel: Linux version 6.18.64-1.qubes.fc41.x86_64 ...
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
# PR branch
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

## Normal use

With the PR build, `systemcheck --cli` ran to the end as `user` on a Whonix-Workstation and a Whonix-Gateway qube, calling privleap actions (`leaprun system-ready-check`, `leaprun read-systemctl-logs-failed-units-pretty`) with no sudo password prompt ([`logs/regression-systemcheck-cli.log`](logs/regression-systemcheck-cli.log)). It exited 1 on both: the test qubes had failed units, so the system-ready check failed, and `helper-scripts` `3:55.8-1` had been installed without `uuid-runtime`, so the upgrade simulation failed. There is no `systemcheck --cli` run on master to compare.

## Repository CI suite

The repository's CI runs the dist-ai `systemcheck-tests` suites. They ran in a `debian:trixie-slim` container on master and on the PR branch, with dist-ai and helper-scripts at their `ai` lines (`dc4e141b` and `d247a46b`). The script is [`logs/run-dist-ai.sh`](logs/run-dist-ai.sh). Both runs have the same 125 failing test names, so the change adds no failure ([`logs/dist-ai-tests-base.log`](logs/dist-ai-tests-base.log), [`logs/dist-ai-tests-head.log`](logs/dist-ai-tests-head.log)). The failures are already on master, because dist-ai's `ai` line is ahead of systemcheck master. The suites don't test the five removed rules.

## Not covered

- The `dmesg` rule's removal is shown by `sudo -l`, not by a live call.
- No `systemcheck --cli` run on master.
- The end-to-end run is from the earlier commit. The rewritten commit has the same tree.

## Files

- [`logs/before-base.log`](logs/before-base.log): master build, `visudo -c`, `sudo -l -U user`, `sudo -n` checks.
- [`logs/after-head.log`](logs/after-head.log): PR build, same checks.
- [`logs/regression-systemcheck-cli.log`](logs/regression-systemcheck-cli.log): `systemcheck --cli` on both qubes.
- [`logs/dist-ai-tests-base.log`](logs/dist-ai-tests-base.log), [`logs/dist-ai-tests-head.log`](logs/dist-ai-tests-head.log), [`logs/run-dist-ai.sh`](logs/run-dist-ai.sh): CI suites.

The 13 Dec logs come from `proofs/Kicksecure__systemcheck__8/logs/`, with lab qube names replaced by role names. The README in that folder says all five removed commands returned exit 0 on master. The table above gives the exact results from the log.

Written with AI assistance: AI agents found the leftover rules, rewrote the commit, ran every test on the lab and wrote this page; nothing was re-run by hand.

<!-- models: Kicksecure/systemcheck#8 -->
## Models used for each step of Kicksecure/systemcheck#8

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json, session ses_d97d750e3ffeJMrD6uHXSsFVVX) |
| verification | Gemini 4 Carbon (lane L5b, 13 Dec Qubes-Whonix 18 end-to-end run); Claude Fable 5.2 and Gemini 4 Carbon (advisory review, attribution.json); this rework: dist-ai suites on master and branch and log checks by Claude Opus 5.5 |
| code | original patch Gemini 4 Neon and Gemini 4 Carbon (attribution.json, session ses_da7909c37ffe5Dsrj3QQ4YhLsW); rewritten by hand in lane RESUBMIT-V3-Kicksecure-systemcheck by Claude Opus 5.5 (same tree), commit message by Claude Opus 5.5 |
| review | earlier pre-posting review: unknown (attribution.json, lane JQ-L5b has no session record), this rework: plan critique Gemini 4 Neon (council round 1; GPT 6.3 Astra returned empty), shape review GPT 6.3 Astra (council round 2, ship, tree bac8eb6d), prose cut and reader rounds 1-3 GPT 6.3 Astra, hold fix 16 Dec: plan critique GPT 6.3 Astra (council round 3); after the orchestrator's 09:17Z decision the Mandatory Checklist was removed and cut-only prose round 4 (granted) ran with cuts and reader by GPT 6.3 Astra, clean |
| text | original body Gemini 4 Neon; 13 Dec body edit drafted by Gemini 4 Carbon (lane L5b) and applied by lane JQ-L5b (model unknown); this rewrite: Claude Opus 5.5 (prose_writer.py, clean context; writer gate, Fable unavailable), cuts by GPT 6.3 Astra; disclosure sentence, title and proof README by Claude Opus 5.5; hold fixes 16 Dec (template checklists removed entirely, per orchestrator decision): Claude Opus 5.5, round-4 cuts by GPT 6.3 Astra |
| kind judgement | original tag: unknown (no record in attribution.json); [bug:low] kept by Claude Opus 5.5 in this rework, same as issue #7 |
<!-- /models: Kicksecure/systemcheck#8 -->
