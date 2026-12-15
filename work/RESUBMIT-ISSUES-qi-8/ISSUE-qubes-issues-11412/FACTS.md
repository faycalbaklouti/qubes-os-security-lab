# Fact list for QubesOS/qubes-issues#11412 (D1.1, D1.2)

Written 14 Dec 2026 from the proof README, scripts and logs (tracker commit cb6b764d, folder `proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube`), the issue and PR as read from the snapshot of 15:59 UTC, the priority judge's record (PRIO-PARANOID, 14 Dec 04:35 UTC) and the qubes-doc Salt page. Not from the earlier body.

Placement: V visible, F fold, P proof folder only, X dropped.

| # | Fact | Source | Place |
|---|---|---|---|
| 1 | After a backup holding a qube named `disp-mgmt-<target>` is restored with `qvm-backup-restore --paranoid-mode`, the next qubesctl run for `<target>` starts that qube and uses it as its management DispVM | README three-arm table; logs/arm-stock.log (`Starting qube disp-mgmt-...`) | V |
| 2 | qubesctl lets its management DispVM call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root and copies the target's rendered pillar into it | README, first paragraph | V (one clause: "allowed to run commands as root in the target"); the service names X |
| 3 | The backup's author controls the restored qube's name and private volume; the test qube's own `qubes.SaltLinuxVM` sits in `/usr/local/etc/qubes-rpc/`, which is on the private volume | scripts/setup.sh; README | V |
| 4 | Paranoid mode is the restore mode for backups that are not trusted (manpage: "defend against potentially compromised backup") | qvm-backup-restore(1); PRIO-PARANOID | V (one clause) |
| 5 | Boundary: a qube restored from an untrusted backup gets root in an existing qube that was never part of the backup | README; arm-stock.log | V (first sentence) |
| 6 | Preconditions: the restore in paranoid mode (command line only, rare), a restored qube named after an existing qube, and a later qubesctl run that includes that qube (`--targets`, `--all`, `--app`, `--templates`) | PRIO-PARANOID; `qubesctl --help` in the Salt doc | V (one sentence) |
| 7 | Shown on Qubes OS 4.3.2 (qubes-mgmt-salt-admin-tools 4.2.4-1, qubes-core-dom0 4.3.53-1) in a KVM VM: `qubesctl --skip-dom0 --targets=<target> --show-output test.ping` printed the restored qube's own output, and a file in the target then held `uid=0(root)` and "written as root over qubes.VMRootShell from disp-mgmt-<target>"; dom0 logged `qubes.VMRootShell+: disp-mgmt-<target> -> <target>: allowed` | logs/arm-stock.log | V (decisive lines), F (the run) |
| 8 | The target in the test was an AppVM; a template as target was not tried with the restored qube | README | X (no claim about templates is made) |
| 9 | The pillar copy was "not checked in this run" for 4.2.4-1 (seen on main) | README table | X (no pillar claim in the issue) |
| 10 | Salt doc: "for each target qube, `salt-ssh` is started from a temporary qube ... because they are temporary, the compromise cannot spread from one qube to another" | https://doc.qubes-os.org/en/latest/user/advanced-topics/salt.html#configuring-a-qube-s-system-from-dom0 | V (source of Expected) |
| 11 | Fix: QubesOS/qubes-mgmt-salt#50, open, no review or comment yet. Its code is being revised in another lane (the design may change from a random name suffix to refusing a taken name), so the issue names no mechanism and makes no "after" claim of its own | PR snapshot; RESUBMIT-CODE-mgmt-salt plan | V (link only) |
| 12 | Check: `qvm-ls --raw-list | grep '^disp-mgmt-'` while no qubesctl run is in progress (run in the test; it printed the restored qube); remove such a qube before the next run | README "Am I affected"; arm-stock.log | V |
| 13 | On 4.3.2 a management DispVM whose start failed also stays behind halted under that name | README start-failure table | X (the check sentence covers it: "look at any qube this prints") |
| 14 | The test qubes were named `e2e-u17r2-victim` and `disp-mgmt-e2e-u17r2-victim`; public excerpts use the role names `work` and `disp-mgmt-work` (qubes-code-quality C4.4) | scripts/lib.sh | F (said in the fold's summary) |
| 15 | The marker file is `/tmp/u17r2_root_proof`, the name the service script in the proof folder writes | scripts/qubes.SaltLinuxVM | V and F, kept as the script has it |
| 16 | Environment details, lab-only settings (lightdm autologin for the restore's GUI session), other arms, start-failure runs | README | P |
| 17 | Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cb6b764d49b4a3563a71780db4242607d4289d9c/proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md | tracker | V |
| 18 | Models (RESUBMIT-ATTRIB/attribution.json): finding Gemini 4 Carbon, verification Claude Opus 5.5 and Gemini 4 Neon, review Claude Opus 5.5; this text Claude Fable 5.2; critics of this text from the council record | attribution.json | V (model line) |

Thread state: no comment on the issue in the snapshot of 15:59 UTC (a live re-read at 16:4x UTC hit the anonymous rate limit); body sha256 94bdf879.... andrewdavidwong set C: core, needs diagnosis, pr submitted and affects-4.3 at 14:59 UTC; no `security` label. Nobody has quoted any sentence of the body.

Kind and priority: `[sec:mid]` stays. R/SEC-KIND-XFAM confirms no kind change; the priority judge kept mid on 14 Dec (PRIO-PARANOID: rare path, but the documented answer to an untrusted backup). The issue and QubesOS/qubes-mgmt-salt#50 share the tag.

Title: stays `qubesctl: a qube named disp-mgmt-<target> from an untrusted backup gets root in <target> [sec:mid]`. The clarity judge set it on 14 Dec 04:23 UTC after the user asked that the title show the grounds. The style checker warns about a `word:` prefix; `qubesctl` here is the command the user runs, not a component label, and the task allows a title change only with a kind change.
