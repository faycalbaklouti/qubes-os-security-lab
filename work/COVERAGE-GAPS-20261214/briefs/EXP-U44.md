# EXP-U44: The CTAP and U2F proxy, run end to end with an emulated security key

| Field | Value |
|---|---|
| Rank | 14 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u44` |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Coverage table rows | 44 |

## Why it matters

`qubes-app-u2f` lets a browser qube use a FIDO token that is plugged into sys-usb, through the services `u2f.Authenticate`, `u2f.Register`, `ctap.GetInfo` and `ctap.ClientPin`. The attacker is a compromised browser qube that wants to use the token for credentials that are not its own, lock the token, or reach sys-usb. The boundary is client qube to the service in sys-usb and on to the token, with policy per key handle.

The audit read and unit-tested this code: `audit/phase2/usb-u2f.md`, ledger s6, and lane L1c, which says "All new evidence is harness/container tier." `audit/tcb/historical-qsb-gap-components.md` finding 04 states that `ctap.ClientPin` forwards `setPIN`, `changePIN` and `getPinToken` without filtering, so a permitted qube could set a PIN on a fresh token or burn its PIN retries. That statement comes from source reading. Nothing here ever ran with a token. Lane IF12 of the 13 Dec plan, which would have taken the user-reported CTAP bugs, never started.

## Already covered (read first, don't repeat)

- The three documents above; advisories 13, 25, 41 and 50; `reproducers/H07-H08-u2f-splitgpg2-qvm-template` in the tracker.
- EXP-U14: Global Config's policy generation, including `usb_devices.py`.
- EXP-U28: `ctap-proxy.rst` has a per-qube section that is outdated for 4.3; on 4.3 Global Config writes `50-config-u2f.policy`.
- qubes-issues label `C: CTAP/U2F proxy`: four open bugs without assignee on 13 Dec.

## Scope

`QubesOS/qubes-app-u2f` `main` at `c3e581b` (v2.0.8): `qubesctap/`, `qubes-rpc/ctap.ClientPin`, `ctap.GetInfo`, `u2f.Authenticate`, `u2f.Register`, `qubes-rpc-policy/*`, `post-install.d/30-qubes-ctap.sh`. `QubesOS/qubes-python-fido2`. The U2F handler of `qubes-desktop-linux-manager`'s Global Config.

## Method

1. Build the private lab with a USB controller for sys-usb and an emulated authenticator on it: one of QEMU's emulated FIDO devices on the lab's xHCI controller, or a software token through `uhid` inside sys-usb if the host's QEMU has none (`BRIEF.md` names both ways).
2. Run registration and authentication from an allowed qube with python-fido2 scripts, then from a qube without policy.
3. Key-handle scoping: with the policy lines Global Config writes, can qube A use a credential that qube B registered?
4. `ctap.ClientPin` from a permitted qube: set a PIN on a fresh token, send wrong PINs, and see whether the proxy filters or counts. This confirms or refutes finding 04.
5. Oversized and malformed requests to the services in sys-usb, two tokens at once, and what the user sees.
6. If finding 04 is real, write the smallest fix (an allow-list of sub-commands), test before and after, and run normal use against a WebAuthn test server in a container.
7. While the lab is up, triage the four open `C: CTAP/U2F proxy` reports, under the issue-fix rules (`ISSUE-FIX-CLAIMS.txt`, at most two fixes).

## Expected proof

Lab logs for each case. A patch with tests. A planned issue or pull request text only where a user report matches or the claim bar is met.

## Standard lane rules

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u44-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U44/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.
