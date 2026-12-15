# EXP-U36: What is new on main, run live: deferred templates, the log service, vm-config, preloads

| Field | Value |
|---|---|
| Rank | 6 |
| Category | `architect` |
| Hosts | aws4 (an overlay of the EXP-U34 lab), aws2 (harness) |
| Effort | 8 to 10 hours |
| Depends on | EXP-U34 |
| Coverage table rows | 33 |

## Why it matters

R4.4 changes how a qube is tied to its template and where its logs go.

Deferred templates (Summit talk "Quality of life improvements in Qubes OS") let the template of a running qube be changed; the change is applied at shutdown. The code is on `qubes-core-admin` `main` only: `qubes/vm/appvm.py` `apply_deferred_template()`, `qubes/vm/dispvm.py`, and the Admin API argument `admin.vm.feature.CheckWithTemplate+<feature>+deferred` (`qubes/api/admin.py`, `_get_template_feature_options`).

sys-log (Summit talk "sys-log") adds a qrexec service, `qubes.Log`, through which qubes write into a log qube. The receiver is `qubes-rpc/vm-log.c` on `qubes-core-agent-linux` `main` (318 lines, absent on `release4.3`). Its back end is chosen by the QubesDB key `/vm-config/log-backend`.

The attackers are a qube that sends log lines, a qube whose template is switched while it runs, and a compromised template. The boundaries are qube to log qube, and the trust a qube carries over from its old template to its new one (features, tags, firewall, policy rules that match on tags). All of this was read in source only: `EXP-U12/covered-clean.md` section 1.2 for `vm-log.c`, N2-core-fresh for core-admin `main`. None of it ever ran.

## Already covered (read first, don't repeat)

- `EXP-U12/covered-clean.md` 1.2: `vm-log.c` lines 1 to 319 (name check, 4096-byte line limit, display sanitising, `"%s"` format).
- `EXP-U13/covered-clean.md`: Whonix features are read from the active template until shutdown (`qubes/features.py:193-200`).
- `EXP-U7/covered-clean.md` section 4 (life cycle of preloaded disposables on 4.3.2), advisory 49, and the coverage page's row U7-02 (a preload keeps old features; the patch was rejected).
- `EXP-U27/covered-clean.md`: deferred netvm changes on paused qubes (`qubes/vm/mix/net.py`).
- EXP-U23: the Admin API call matrix and its property-test harness, `lab-host-aws3/proptest.py`, which can be reused.
- `UPSTREAM-DELTA-REVIEW-20261214/leads/`: today's leads on new core-admin commits.

## Scope

1. `qubes-core-admin` `main` (record the head) against `release4.3`: `qubes/vm/appvm.py`, `qubes/vm/dispvm.py`, `qubes/vm/mix/dvmtemplate.py`, `qubes/vm/mix/net.py`, `qubes/features.py`, `qubes/api/admin.py`, `qubes/ext/vm_config.py`, `qubes/ext/admin.py` (protected features such as `deferred-netvm-original`), and the tests `qubes/tests/integ/basic.py` `test_300_deferred_template` and `qubes/tests/integ/dispvm.py` from line 1340.
2. `qubes-core-agent-linux` `main`: `qubes-rpc/vm-log.c` and its packaging (`/etc/qubes-rpc/qubes.Log`). Search every `QubesOS/*` main branch and the open pull requests for `qubes.Log` and `log-backend` to find the sender side and the policy. Write down what exists and what does not.
3. Other main-only changes the Summit talks name that touch a boundary: qubesd's caches and their invalidation (the MCP talk mentions a cache-invalidation bug fixed upstream: find that commit), API-call tracing, and per-qube memory reporting.

## Method

On an overlay of the EXP-U34 lab:

1. Deferred template. For an AppVM, a named disposable, and a disposable template with running and preloaded disposables: change the template while the qube runs, then check before and after shutdown. Check the effective features (active against deferred), tags, firewall, `default_dispvm`, policy decisions that depend on template-derived tags (Whonix `anon-vm`), which template the root volume really comes from, what `admin.vm.feature.CheckWithTemplate` answers with and without `+deferred`, and whether a qube with limited Admin API rights can set or see deferred state it should not. Rerun EXP-U23's matrix for the new and changed methods.
2. `qubes.Log`. Who may call it under the default policy. A flood of lines: does it fill the log qube's disk, can one qube starve the others. Control characters and forged identities in lines (the service takes the name from `QREXEC_REMOTE_DOMAIN`: confirm it). The `file://` back end's path handling. What senders do when the log qube is down. Add an ASan and UBSan build of `vm-log` with a small harness.
3. vm-config. Which features reach `/vm-config/`, the size limits, and whether a qube can influence another qube's `/vm-config/`.
4. Preloaded disposables on main: rerun EXP-U7's life-cycle checks.

## Expected proof

For each feature a table (case, expected, observed) with logs from the lab, plus the harness output. A patch with a before and after run for anything found.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u36-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U36/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
