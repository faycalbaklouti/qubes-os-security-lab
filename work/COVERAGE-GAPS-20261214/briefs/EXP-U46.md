# EXP-U46: qubes-builderv2's job graph and caches, and the CI templates around it

| Field | Value |
|---|---|
| Rank | 16 |
| Category | `gemini-neon` |
| Hosts | aws2 (containers), aws4 private lab `u46` for the Qubes executor |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 64, 66 |

## Why it matters

Every Qubes package, template and ISO comes out of qubes-builderv2. The Summit talk on it says: "Recent work added a real dependency graph between build jobs, caching of sources and build artifacts so unchanged components are never rebuilt."

A cache turns one bad build into many. The attacker EXP-U13 already assumed is a compromised build cage (a disposable or a container) or a poisoned source. If such a cage can put something into a cache that a later, different job trusts, then the copy-out isolation fixed in `qubes-builderv2#274` is bypassed in time and not in space.

EXP-U13 audited the tree at `12fc331b832e` for signature checks, the executors' copy-in and copy-out, and publishing. The files that hold the new logic appear in no review record: `qubesbuilder/jobs.py` (344 lines), `cli/cli_list_deps.py` (265), `cli/cli_cleanup.py` (435), the `cache_dir` in `config.py`, and `executors/windows.py` (501).

Around the builder, the GitLab templates of `QubesOS/qubes-continuous-integration` are included by 121 of the lab's repositories. They got one note in sub-f1 ("CI TOCTOU hardening note"), and the 13 Dec plan looked at them and put them off. There the attacker is a contributor whose merge request runs in CI. The boundary is an untrusted build step or merge request to artifacts that other jobs or the signing stage consume.

## Already covered (read first, don't repeat)

- Ledger s5b; N4-builder-github-qubsd; `EXP-U13/SUMMARY.md` and `covered-clean.md`, EXP-U13-ver.
- Advisories 53 and 63; proofs `QubesOS__qubes-builderv2__272`, `__273`, `__copy-out-isolation`, `__publish-state-fixes`.
- sub-f1 and sub-vf1 (ISO and template signature checks; the openQA trigger concern was refuted); L8-e2e-build-boot (the pipeline run in the `qubesos-ci` container).
- Our open builderv2 pull requests #272 to #274 and the held publish-state fix stay as they are.

## Scope

`QubesOS/qubes-builderv2` `main` (fetch again; `12fc331` on 14 Dec): `qubesbuilder/jobs.py`, `cli/cli_list_deps.py`, `cli/cli_cleanup.py`, `cli/cli_package.py`, `cli/cli_installer.py`, `config.py`, `executors/{windows,qubes,container,local}.py`, cache use in the plugins (`chroot_*`, `source*`, `build_*`, `template`, `installer`), `.gitlab-ci.yml`. `QubesOS/qubes-builderv2-github` at `4d5630e`. `QubesOS/qubes-continuous-integration` (clone on aws2): `gitlab-base.yml`, `gitlab-host.yml` and the scripts they call. `QubesOS/openqa-tests-qubesos` only where CI hands merge-request content to it. Never touch the project's real runners.

## Method

1. A cache map first: every cache (build-root caches, source cache, reused artifacts, the template cache for the ISO), its key (what goes into the decision "unchanged"), who can write it, who reads it, and whether content is verified on read or trusted by path.
2. Hostile-cage tests, in the nested Qubes lab and with podman as EXP-U13 did: a build step that changes files outside its output, seeds a cache entry for another component or a later version, races the copy-out, or plants symlinks in cache directories. A later clean job must never consume any of it.
3. The dependency graph: can a component's own metadata (`.qubesbuilder` in an untrusted repository or branch) make jobs run in another component's context, skip a verification stage, or name paths outside its tree?
4. The Windows executor: how commands and artifacts cross to the Windows build machine, and how they are quoted.
5. The CI templates, by reading only: which jobs run merge-request code with access to secrets, caches or protected runners, and what is shared between merge-request pipelines and protected branches.

## Expected proof

The cache map. Test logs, stock against patched. A run of the `qubesos-ci` test suite for regressions.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u46-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U46/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
