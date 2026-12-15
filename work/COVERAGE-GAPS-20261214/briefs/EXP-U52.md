# EXP-U52: Community tools and template recipes nobody has opened: RF Swift, the Terraform provider, qubes-air, qubes-task, Kali

| Field | Value |
|---|---|
| Rank | 22 |
| Category | `gemini-neon` |
| Hosts | aws2 (clones), aws3 private lab `u52` |
| Effort | 7 to 9 hours; can be split in two (tools, Kali) |
| Depends on | nothing |
| Coverage table rows | 75, 89 |

## Why it matters

The scope names tools that users run around Qubes. Five have no record in the tracker or in any lane.

- RF Swift (github.com/PentHertz/RF-Swift; Summit talk "RF Swift on Qubes OS"; Qubes support since its version 4.1). Its guide installs into a TemplateVM with a script piped from the network into a shell, runs Podman as root "without sudo", and maps `/dev/bus/usb` into containers full of radio tools.
- deeplow's Terraform provider (Summit talk "Terraforming the Qubes Landscape"; the submodule `qubes-terraform` at `5f8494d` in github.com/deeplow/qubes-mgmt-tool-parity). It drives the Admin API from a management qube.
- `slchris/qubes-air`: remote qubes on cloud machines over RemoteVM, built with Terraform or OpenTofu and Salt.
- unman's qubes-task: it installs packaged Salt formulas into dom0 from his own repository and key. Only the formulas themselves (`shaker`) were audited.
- Kali. The Qubes repositories for 4.3 have no Kali template (`templates-community` holds Kicksecure and Whonix only). Users follow recipes that add Kali's repository to a Debian template or install the ISO as an HVM.

The attackers and boundaries differ. For the installers: a network or upstream attacker to a template that every qube based on it inherits, or to dom0 (qubes-task). For the management tools: the management qube to qubes and dom0 beyond what the user meant to hand over. For RF Swift: a hostile radio or USB device to a container to the qube, plus whatever the tool changes in sys-usb. The expected value per tool is low to medium. They are cheap to read.

## Already covered (read first, don't repeat)

- None of these five.
- Related: ledger c3 and advisory 56 (the `shaker` formulas; proofs `unman__shaker__*`); EXP-U30 (guides that pipe scripts into a shell or install qube-built packages into dom0); ADV20-REMOTEVM; EXP-U23 (management qubes); EXP-U43 (qubes-mcp, a separate lane); `docs/community-devuan-template-audit.md` (how a community template was assessed); EXP-U40 (the template inventory).

## Scope

- RF Swift `main` and its latest release: `get_rfswift.sh`, the Qubes-specific code paths (search the source for `qubes`), the guide at rfswift.io/docs/guide/qubes-os/, and where its container images come from (signed or not, pinned by digest or not).
- `qubes-terraform` at the pinned commit and its upstream repository (resolve the submodule URL), and what `qubes-mgmt-tool-parity` says it should do.
- `slchris/qubes-air`: the Terraform, Salt and console code.
- qubes-task and the repository definition and key it installs in dom0 (find them from unman's GitHub account and the forum topic).
- Kali: `Qubes-Community/Contents` `docs/os/pentesting/kali.md` in the lab's clone, and the most-viewed current forum recipe.

## Method

For each tool: clone it on aws2 and record the commit. List what it installs or changes in dom0, in templates and in policy. Say who is trusted for code (repository, key, TLS only, digest). Say what a hostile peer on its interface can do.

Run each one in the private lab as documented, as far as that works without radio hardware or a cloud account; for qubes-air run the local parts only and say what was not run. For the Terraform provider and qubes-air, evaluate the policy they ask the user to install with EXP-U7's matrix tool. For Kali, build the template by the recipe and take EXP-U40's inventory of it.

## Expected proof

One row per tool: what it changes, whose code it trusts, confirmed live or read only. Findings with a before and after run. Reports go to each project's own tracker through the judge queue, issue first. Forum recipes are tracker-only.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u52-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U52/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
