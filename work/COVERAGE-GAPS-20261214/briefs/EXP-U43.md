# EXP-U43: qubes-mcp: an untrusted AI client behind dom0 wrapper services

| Field | Value |
|---|---|
| Rank | 13 |
| Category | `architect` |
| Hosts | aws3 private lab `u43`, aws2 (clone) |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 88 |

## Why it matters

qubes-mcp (github.com/alex-schose/qubes-mcp, release 1.2.0 of 25 October 2026; Summit talk "Qubes MCP Server") gives an AI agent in a dedicated qube a slice of the Admin API. The agent may create, run, clone, network and destroy qubes that carry the `ai-managed` tag. The project installs dom0 services (`qmcp.*`, for example `qmcp.SpawnAIManagedQube`, `qmcp.AttachDeviceAIManaged`, `qmcp.SetFeatureAIManaged`), a policy file (`policy/30-mcp-control.policy`) and a dom0 GUI (`qmcp-gui`).

The caller is untrusted by design. So every wrapper is dom0 code that parses hostile input, and one mistake is a path from a prompt-injected agent to qubes outside the tag, or to dom0. The attacker is the hub qube (`mcp-control`) or any `ai-managed` qube. The boundaries are the tag's scope against everything else, and the wrappers against dom0. The project's README asks for review by people who know the Admin API and qrexec policy.

The project is not in the lab's clones and has no record in the tracker.

## Already covered (read first, don't repeat)

- Nothing on this project.
- Related: EXP-U23 (scoped Admin API from management qubes; its findings 01 and 04 are tag mistakes of the same class: unprotected `backup-restore-*` tags), EXP-U7 (policy matrix tool), EXP-U17 (the policy parser and `@tag:` handling), ADV20-REMOTEVM.

## Scope

The repository at its latest release tag and at `main` (clone on aws2 and record both commits): `policy/`, the dom0 services and their helpers, the installer and uninstaller, the MCP server that runs in the hub, the `qmcp` command, `qmcp-gui`, and the changelog entries that describe fixed boundary breaks. The Summit talk mentions four breaks found by the author's own audit: check that each fix holds.

## Method

1. Install it in the private lab on Qubes OS 4.3.2 as its README says.
2. Policy: evaluate the installed policy together with Qubes' own, using EXP-U7's matrix tool, with qubes inside and outside the tag, guarded qubes, projects and leads. List every allow from a source in AI space to a target outside it or to dom0, and justify or report each.
3. Wrappers: read each dom0 service line by line. Look at argument and payload parsing, name and tag checks, the gap between a check and the qubesd call it guards, locks, error paths that leave a qube tagged or untagged, and quoting when tools are called. Then drive the services from the hub with a property-test harness in the style of EXP-U23's `proptest.py`: after every call that is not refused, compare `qubes.xml` and the policy directory for changes outside AI space.
4. Test the known hard spots live: tag changes (self-tagging, tags inherited on clone and on disposables, a qube restored from a backup that carries the tag); the template and `default_dispvm` of spawned qubes; net qube chains (the "project proxies" of 1.2.0); device attach between AI qubes; feature writes (which features change behaviour on the dom0 side: `service.*`, `vm-config.*`, menu entries); names and labels shown in dom0 (markup in `qmcp-gui` and in notifications); and limits on disk and on the number of qubes.
5. Reports go to the project through its own channel (read its `SECURITY.md`; issues are open on the repository). Prepare texts only, for the judge queue, issue first.

## Expected proof

The policy matrix result. The harness's call log with any change found outside AI space. For each finding a before and after run with the patched wrapper.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u43-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U43/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
