# EXP-U37: SecureDrop Workstation, installed and checked as a whole

| Field | Value |
|---|---|
| Rank | 7 |
| Category | `gemini-neon` |
| Hosts | aws4 private lab `u37` (20 GiB) |
| Effort | 9 to 12 hours |
| Depends on | nothing |
| Coverage table rows | 85 |

## Why it matters

SecureDrop Workstation turns a Qubes machine into a newsroom tool. It creates its own qubes (sd-app, sd-proxy, sd-gpg, sd-devices, sd-viewer, sd-log, sd-whonix), installs dom0 policy files (`files/31-`, `32-` and `36-securedrop-{admin,journalist}.policy`) and applies its own Salt states (`securedrop_salt/*.sls`, `admin_salt/*.sls`). Its users are high-value targets. It also leans on the newest Qubes features: the Summit talk "Making Qubes and SecureDrop better, together" names preloaded disposables and QubesDB vm-config.

The attackers are a malicious submission opened in sd-viewer, a compromised sd-proxy (it talks to the server over Tor) and a compromised sd-devices (USB export). The boundaries are those qubes to sd-app and sd-gpg, which holds the submission key, and any of them to dom0.

The audit read the code (ledger c1, 9 Dec: every file, patches with unit tests) and tested one dom0 tool on bare metal (proof `freedomofpress__securedrop-workstation__2071`). It never installed the workstation. So the policy as installed, next to Qubes' own policy, was never evaluated, and no qube of it was ever attacked from the inside.

## Already covered (read first, don't repeat)

- `runs/expansion-20261209/lane-c1-top-community/SUMMARY.md` and `coverage.md`, rounds 2 and 3; ledger `c1-top-community-coverage.md`.
- `runs/master-completion-20261211/sub-v3-adversarial-p6b-qubes-and-securedrop/REPORT.md`, advisory 55.
- Proofs `freedomofpress__securedrop-workstation__2071` and `__issue-2070`; lane SDW-2070 is blocked as a duplicate of that PR. Don't open anything on #2070.
- EXP-U7: the policy matrix tool (`EXP-U7/policy-matrix/policy_matrix.py`) and its method.

## Scope

`freedomofpress/securedrop-workstation` `main` (lab clone at `0b340c0`, 7 Dec 2026; read `VERSION`): `files/*.policy`, `securedrop_salt/`, `admin_salt/`, `securedrop_shared/`, `sdw_updater`, `sdw_notify`, `sdw_util`, `securedrop_manage`, `rpm-build/`. `freedomofpress/securedrop-client` `main` (`72630be6`): client, export, log and proxy. The RPMs and Debian packages built from them, and the project's package repositories and keys.

## Method

1. Provision the workstation in the private lab with the project's documented development or staging setup (its `Makefile` targets and `docs/`); record which one. Use a throwaway submission key and a stand-in server: the SecureDrop development server in a container on the lab host, or the project's test fixtures. Never use a real SecureDrop instance.
2. Dump the installed policy and evaluate it with EXP-U7's matrix tool: every service, every source, every target, with the SecureDrop qubes and tags present. List every allow that goes from a less trusted SecureDrop qube to a more trusted one or to dom0, and compare the list with the project's own threat model (`docs/`, `architecture-decisions/`).
3. Live checks from each attacker position, as root in a throwaway copy of sd-viewer, sd-proxy and sd-devices: which qrexec calls succeed; what reaches sd-gpg and how the caller is checked; the export flow to USB; the logging path into sd-log (flood, forged lines); the vm-config values each qube sees; preloaded sd-viewer disposables (does a viewer ever see a second submission, is state left between sources); and `sdw_updater`, a dom0 GUI that reads output from qubes.
4. Read the project's `SECURITY.md` before proposing how anything is reported. A public issue is prepared only if their policy allows it and the claim bar is met.

## Expected proof

The installed versions. The policy matrix result files. For each attacker position a log of calls and results. For each finding a patch with a before and after run in the lab.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u37-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U37/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
