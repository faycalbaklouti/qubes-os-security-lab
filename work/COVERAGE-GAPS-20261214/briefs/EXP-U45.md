# EXP-U45: The qubesos Ansible collection on a real system: what policy it writes

| Field | Value |
|---|---|
| Rank | 15 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u45` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 63 |

## Why it matters

The Summit talk on automation presents the qubesos Ansible collection, shipped from the Qubes repositories. Its playbooks set up split-SSH, split-GPG, U2F, bind-dirs and services, and they "write qrexec policies for exactly the client/vault pairs you asked for": `playbooks/split_ssh.yml` writes `/etc/qubes/policy.d/30-split-ssh-<vault>.policy` from `templates/split-ssh.policy.j2`, and `playbooks/split_gpg.yml` writes `30-split-gpg-<vault>.policy`.

A playbook that writes policy is dom0 code whose output decides who may reach a vault. One attacker is a qube that should not reach the vault but does, because the generated policy is wider than what was asked for: wrong order against `90-default.policy`, or a variable used without a check (qube names, `agent`, the `policy` action). The other is a managed qube that influences what the playbook does in dom0 or in other qubes, since everything Ansible reads from a qube is untrusted. The boundaries are client qubes to vaults, and managed qube to dom0.

Ledger s5a read the collection at `71aa2456e238` and fixed two low items with `ansible-playbook` in a container. The collection never ran on Qubes, and the policy it writes was never evaluated. N2-core-fresh says: "The Ansible playbook and the i3 binding were not executed."

## Already covered (read first, don't repeat)

- Ledger `s5a-salt-ansible-aem-coverage.md` rows 15 and 16 and its review 07; advisory 42 (`qubes-ansible`: guard bypass, `put_file`, disposable name collision).
- EXP-U17 and its verifier lanes: the same design questions for Salt's management disposables.
- EXP-U7's policy matrix tool; K2-e2e-apps and K4-final (split-ssh live); EXP-U28 (split-gpg pages).
- EXP-U30's note that `qubesctl` copies all of `/srv` into each management disposable.

## Scope

`QubesOS/qubes-ansible-collections` `main` at `71aa245` (19 Nov 2026): `playbooks/{bind_dirs,qsvc,qubes_u2f,split_gpg,split_ssh}.yml`, `playbooks/templates/*.j2`, `roles/{bind_dirs,qsvc_dom0,qsvc_qube,split_gpg,split_ssh}`, `tests/`, `rpm_spec/qubes-ansible-setup.spec.in`. `QubesOS/qubes-ansible` `main` at `81a852b` as the transport (the connection plugin, the strategy guard, the modules).

## Method

1. Install the packages from the Qubes repository in the private lab and record the versions. Build from source only if they are not published.
2. Run each playbook as its README documents: one client and one vault; several clients and vaults; names with unusual but valid characters; a rerun; and removing a pair (are old allow lines removed?).
3. After each run, dump the policy, run `qubes-policy-lint`, and evaluate the services involved (`qubes.SshAgent`, `qubes.Gpg`, `qubes.Gpg2`, `u2f.*`, `ctap.*`) with EXP-U7's matrix tool. The allowed set must equal the pairs that were asked for.
4. Hostile-qube cases: a managed qube that returns crafted facts or file contents, long output with terminal escape sequences, a qube shut down or replaced in the middle of a play. Record what runs in dom0 and what runs in a management disposable, and which files and secrets are copied into which qube.
5. While the lab is up, triage the five open `C: Ansible` user reports under the issue-fix rules (IF11's share of this component, at most two fixes).

## Expected proof

For each playbook the generated policy files and the matrix result. Logs of the hostile-qube cases. Patches with a before and after run and the collection's own `tests/` passing.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u45-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U45/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
