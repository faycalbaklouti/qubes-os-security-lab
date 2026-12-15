# EXP-U15 adversarial verification summary (`EXP-U15-ver`)

Verifier: `anthropic/claude-fable-5-2` (direct), separate from the audit lane (Gemini 4 Neon). All live runs were made
in a private nested Qubes OS 4.3.2 lab (`exp-u15-ver-1`, dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213`,
`qubes-core-dom0 4.3.53`, KSM on at L0), which was destroyed after the evidence was copied out. Nothing was posted on
GitHub issues or PRs, mailing lists or Matrix. The only public action is five proof folders in the tracker, pushed
with `publish_and_push.py`.

## Per-finding table

| Finding | Component | Verdict | Evidence tier | Kind and priority | Path | Proof permalink |
|---|---|---|---|---|---|---|
| `EXP-U15-01` | `Whonix/whonix-firewall`, `enable-firewall` `firewall_lockdown()` | **downgraded**: real, but low and not security; duplicate of a public forum report; patch reworked | Live end to end: real Whonix-Gateway 18 and Workstation 18 on nested Qubes OS 4.3.2 (KSM on at L0), real Tor, captures in sys-firewall and sys-net. Before: shipped 3:18.9-1 and stable 3:19.5-1. After: 3:19.5-1 + fix as a package in the template. Plus boot with the broken config, normal boot, direct-reload control. Fallback path: function level only (network namespace) | `[bug:low]` | **judge queue**: `EXP-U15-ver-01-whonix-firewall-lockdown-pr.json`, a PR that links the user report at https://forums.whonix.org/t/23583 | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e4a2e2abd9d90267f664e0a43eb05e6a851203ee/proofs/Whonix__whonix-firewall__lockdown-transaction/README.md) |
| `EXP-U15-02` | `Kicksecure/security-misc`, `pam_only_if_su` | **confirmed**: low, not reachable by default (`su` is mode 0744) | Live: real Whonix 18 qube, real `su` and PAM, official 3:54.2-1 before, 3:54.2-1 + fix package after | `[bug:low]` | **tracker-only** (rule 7g: code analysis only, no user report) | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a6c4481a6eecb0d47c7ba3f26934b24cef7d2a56/proofs/Kicksecure__security-misc__pam-su-login-shell/README.md) |
| `EXP-U15-03` | `Whonix/uwt`, `curl.anondist` | **downgraded**: known limitation class, upstream declined an option parser; audit patch dropped | Live: real Whonix 18 workstation and gateway, shipped uwt 3:10.2-1 and stable 3:10.4-1, real Tor, local stand-in proxy. A two-line variant was tested as an edit of the installed file | `[bug:low]` | **tracker-only** (rule 7g: no user report of this symptom) | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b359fb7b4123a7fe3eb0223c7219b8274ba3536/proofs/Whonix__uwt__curl-wrapper-proxy-options/README.md) |
| `EXP-U15-04` | `Kicksecure/security-misc`, `fm_shim_frontend.py` | **confirmed**: low | Function level on a real Whonix 18 qube (installed module, 3:54.2-1 and + fix package); upstream pytest recipe in a container (new test fails before, passes after). Dialog not rendered | `[bug:low]` | **tracker-only** (rule 7g) | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6d6d3a34229cc2f65b234e7c835560f8ea770f64/proofs/Kicksecure__security-misc__fm-shim-symlink-newline/README.md) |
| `EXP-U15-05` | `Kicksecure/security-misc` master, `remount-secure` | **confirmed**: functional regression on master only, not in stable or in Qubes OS 4.3.2 | Live: real Whonix 18 qube, package built from master (3:54.3-1) before, + fix after, real kernel command line parameter and service start | `[bug:low]` | **tracker-only** (rule 7g) | [README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2abd79c3cbe3a68c3b0146febdf3dcc970116cf3/proofs/Kicksecure__security-misc__remount-secure-level-parsing/README.md) |

No finding was refuted outright. No finding meets the bar for `sec`.

## What changed against the audit lane

1. **01, severity.** MEDIUM/security does not hold. On a real gateway only traffic that starts on the gateway itself
   is exposed, for 0.1 to 0.5 s, after a failed `systemctl restart whonix-firewall`. Workstation traffic never left
   (ip_forward is 0; 0 packets in 9 failed restarts). The audit lane's FORWARD numbers came from a namespace with
   ip_forward=1. A default gateway sends nothing the gap would expose. `whonix_firewall` run directly (the menu entry)
   does not lock down at all, and at boot the lockdown runs before the network is up.
2. **01, duplicate.** The same problem was reported on the Whonix forum on 17 Sep 2026 (topic 23583). A Whonix
   developer rated it low, said the step-by-step lockdown is deliberate for boot, and agreed that an atomic swap is
   better when a firewall is already loaded. The first duplicate pass (GitHub and our tracker) missed it; the forums
   were searched afterwards for all five findings (`duplicates/`).
3. **01, patch.** Reworked for the developer's two constraints: one `nft` transaction first, the existing nine
   commands as fallback. 20 added lines, nothing removed. It is faster (30-72 ms against 131-147 ms) and the fallback
   still locks down when the transaction is refused.
4. **03, patch.** The audit lane's fix was a 117-line curl option parser. The project lead wrote in forum topic 23643
   that such a parser should not be written. Dropped. A two-line variant (credentials inside the proxy URL) closes
   the same leak for every spelling and keeps stream isolation; it is recorded as a candidate, not submitted.
5. **02, 04, 05.** Reproduced on real qubes with the real packages, before and after. 02 needs an opt-in that undoes a
   default hardening. 05 exists only on master. None has a user report, so they stay in the tracker with their patches.

## Notes for the orchestrator

- Judge-queue item: `JUDGE-QUEUE/items/EXP-U15-ver-01-whonix-firewall-lockdown-pr.json`. The PR text
  (`planned/pr-whonix-firewall-lockdown-transaction.md`) is a lane draft with verbatim trace extracts; it still needs
  the Opus prose pass, the clarity judge and the maintainer-view review. Whonix/whonix-firewall already has our #21
  and #22 open without a maintainer reaction.
- Possible follow-up lane: a uwt PR for the user-reported `--next`/`-q` problems of forum topic 23643, which could
  carry the two-line variant from finding 03 (`finding-03/variant-on-master.diff`). Not started here.
- Lane dir layout: `finding-NN/VERDICT.md` (reasoning and refutation evidence), `finding-NN/patch/`, `evidence/` (all
  raw logs and captures), `proof/` (the published folders), `duplicates/` (forum and GitHub searches),
  `src/<repo>` (branches `u15-lockdown-transaction`, `u15-pam-su-l`, `u15-fm-shim-newline`, `u15-remount-secure`).

## Evidence notes

- KSM was on at the outer host for every run. The only timing numbers are the gap lengths and function durations of
  finding 01; they come from a nested lab and are stated as such. The pass/fail results do not depend on them.
- The first after-run of finding 02 hit a 20 s limit of the test script on every `su` call and proves nothing; it was
  repeated with a longer limit and both logs are published. The first finding 03 attempt ran in a qube without a
  working Tor port and is published as an empty attempt.
- During the finding 01 fix run another idle test qube was running in the lab; during the stable run it was not.

## Lab cleanup

- The private lab `exp-u15-ver-1` on the build host (QEMU pid 817922) was stopped at 02:36Z on 13 Dec 2026, and
  `/srv/e2e/exp-u15-ver-1` and `/srv/qubes-lab/runs/EXP-U15-ver` were removed there. Checked afterwards: both paths are
  gone, no process mentions the lab, no entry of it is left in the shared known-hosts file, and the other labs on that
  host were not touched. The test qube `u15-kick` and all template changes lived inside the lab and went with it.
- All evidence was copied to `evidence/` in this lane directory before the teardown.
- Temporary files of this lane under `/tmp` on both lab hosts were removed after each use. The local scratch
  directory of this lane is removed at the end of the run.
- No issue, PR, comment, mail or Matrix post was made.
