# Paranoid backup restore keeps some settings, and `net.fake-ip` values are not validated

> **14 December 2026, a separate finding about paranoid-mode restores:** a backup restored with `qvm-backup-restore --paranoid-mode` can carry a qube named `disp-mgmt-<target>`, and the next `qubesctl` run for `<target>` gives that qube root in `<target>`. It was shown live in a nested Qubes OS 4.3.2 lab before and after the fix: [qubes-issues#11412](https://github.com/QubesOS/qubes-issues/issues/11412), PR [qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) `[sec:mid]`, [proof](../../proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/README.md), self-check in [WORKAROUNDS.md §25.1](../WORKAROUNDS.md#251-qubesctl-and-a-restored-disp-mgmt-qube).

> **2 December 2026 update:** The earlier third-pass escalation (`RETRACTED-03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md`) was **retracted from the QSB folder**: [Trace 14](../../traces/14-live-paranoid-restore-tag-escalation-and-dup-ip.txt) manually staged `backup-restore-mgmt`/`tag-created-vm-with` on `untrusted` and `dom0` manually deleted `backup-restore-in-progress` ([bounded note](../../verification/maintainer-triage/11317-bounded-restore-observation.md)). Three narrower `qubes-core-admin`/`admin-client` defense-in-depth bugs (`AdminExtension.on_tag_add` protected-tag bypass in PGP-signed PR [`qubes-core-admin#1010`](https://github.com/QubesOS/qubes-core-admin/pull/1010), restore-tag filtering in [#11358](https://github.com/QubesOS/qubes-issues/issues/11358) / PGP-signed PR [`qubes-core-admin-client#543`](https://github.com/QubesOS/qubes-core-admin-client/pull/543) live-verified in [Trace 52](../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt), and clone-safe duplicate-IP firewall protection in [#11365](https://github.com/QubesOS/qubes-issues/issues/11365) / PGP-signed PR [`qubes-core-admin#1011`](https://github.com/QubesOS/qubes-core-admin/pull/1011) live-verified in [Trace 55](../../traces/55-live-dom0-11365-clone-safe-duplicate-ip-firewall-guard.txt)) plus the `net.fake-ip` validation omission (`XSW-02`) remain valid non-QSB upstream issues.

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder; the CRITICAL rating is withdrawn.** Both reviewers confirmed that a paranoid restore keeps some settings and the `backup-restore-mgmt` tag (XSW-01), but the leftover Admin API rights reach only `admin.vm.List` and `admin.vm.Create.*`, and this was not shown on a live system. `net.fake-ip` values are not validated (XSW-02), but they reach only that qube's own network rules; no security impact was shown. The reworked [`qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) lets only dom0 set or remove `backup-restore-*` tags. Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

## Status after the second review pass

| | |
|---|---|
| **Severity** | MEDIUM for the paranoid restore (XSW-01), the highest rating a reviewer gave; LOW and no security impact demonstrated for `net.fake-ip` (XSW-02). The first pass rated this CRITICAL; that rating is withdrawn. |
| **Qubes threat model** | Outside. A paranoid restore keeps some settings and the `backup-restore-mgmt` tag, but the leftover Admin API rights reach only `admin.vm.List` and `admin.vm.Create.*`, and this was not shown on a live system. `net.fake-ip` values are not validated, but they reach only that qube's own network rules. |
| **How it was shown** | Source reading by both reviewers. Anyone can check the missing `net.fake-ip` validation: in dom0, `qvm-features <qube> net.fake-ip not-an-address` exits 0. No live test of a paranoid restore was run: every model refused it. |
| **Reviews** | XSW-01: both reviewers downgraded it (Gemini to MEDIUM). XSW-02: the Claude lane confirmed the missing validation, and Gemini placed it outside the threat model as LOW. The ledger moved both out of the threat-model folder ([second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md)). |
| **Fix** | [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) lets only dom0 set or remove `backup-restore-*` tags and makes the `net.fake-*` validators run; [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch); [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) rejects a mapped address that is not IPv4. All were rebuilt or repaired and re-tested in the second pass. **Newer verified successors:** the `net.fake-*`/`ipv6` handler commit → commit 2/2 of [`pass2-unified/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-admin-r43.patch) (reworked so it does not duplicate `11317c`'s `net.fake-ip` handler); the `backup-restore-*` tag commit → [`11317a`](../../patches/verified/core-python/11317a-qubes-core-admin-tag-created-vm-with-main.patch); the `vif-route-qubes` IPv4 check → commit 12/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) (identical `git patch-id`); the restore-tag stripping in `qubes-core-admin-client.patch` is probably superseded by [`11317b`](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch) (not identical; overlap not checked). |
| **Workaround** | [WORKAROUNDS.md, section 3](../WORKAROUNDS.md#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01): hardening, not a fix for a shown attack |

## First-pass text, superseded, kept for the record

> The text below is the first-pass advisory as published before the second review pass. Its ratings, threat-model placement, proof claims and patch descriptions are out of date. Where it disagrees with the status above, the status above is correct.

### First-pass title: Paranoid Backup Restore Privilege Persistence & `net.fake-ip` `sys-firewall` `nftables` Injection

| | |
|---|---|
| **Severity** | **CRITICAL** (chain) / **HIGH** (each bug independently) |
| **Qubes Threat-Model Scope** | **In Qubes Threat Model** (`--paranoid-mode` explicitly isolates untrusted backups; `sys-firewall` enforces inter-qube network isolation) |
| **How It Was Proven** | **Live-verified on fully updated Qubes OS 4.3.2 (`latest + security-testing`) `dom0`** + source trace across 4 repositories + behavioral `pytest` regression tests (`3/3 PASS`) |
| **Interacting Packages** | `qubes-core-admin`, `qubes-core-admin-client`, `qubes-core-agent-linux` |
| **Verified Fix** | [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch), [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) |

### Plain-English summary

Two cross-package defects combine to break Qubes OS's `--paranoid-mode` untrusted-backup isolation and allow arbitrary `nftables` ruleset injection inside `sys-firewall`:

1. **Paranoid backup restore lets an untrusted backup create hidden, auto-starting qubes that keep `backup-restore-mgmt` `dom0` Admin API privileges forever (`XSW-01`):**
   When you restore an untrusted backup with `qvm-backup-restore --paranoid-mode`, Qubes runs the restore inside a throwaway Disposable VM tagged `@tag:backup-restore-mgmt`. Live `/etc/qubes/policy.d/85-admin-backup-restore.policy:15-18` grants that untrusted Disposable VM unrestricted `admin.vm.tag.Set *`, `admin.vm.property.Set *`, and `admin.vm.feature.Set *` on every restored qube. When restore finishes, `qubesadmin/backup/dispvm.py:254-271` removes `backup-restore-mgmt` **only from the Disposable VM**, never from the newly restored qubes. A malicious backup can tag a restored qube with `backup-restore-mgmt` (plus `anon-gateway` or any policy tag), hide it with `internal=1`, enable `autostart=True`, and set `virt_mode=pv` + `kernel=""`. On reboot, that hidden qube starts automatically and permanently holds `dom0` Admin API privileges (`admin.vm.Create.*`, `admin.vm.property.Set`, `admin.vm.feature.Set`, `admin.vm.volume.Import`, `qubes.RestoreById`).

2. **Dead IPv4 validation handlers in `qubes-core-admin` let unvalidated `net.fake-ip` values inject `nftables` rules into `sys-firewall` (`XSW-02`):**
   `qubes-core-admin/qubes/vm/mix/net.py:689-735` registers five handlers under `"feature-pre-set:net.fake-ip"`, `"feature-pre-set:net.fake-gateway"`, `"feature-pre-set:net.fake-netmask"`, `"feature-set:net.fake-ip"`, and `"feature-set:ipv6"`. However, `qubes/features.py:71,87` fires `"domain-feature-pre-set:*"` and `"domain-feature-set:*"` (with `feature=`, `value=`, not `name=`, `newvalue=`). All five handlers are completely dead code. Any caller with `admin.vm.feature.Set` (including a `--paranoid-mode` restore VM) can write arbitrary strings into `net.fake-ip`, which `dom0` copies to `sys-firewall`'s QubesDB (`/mapped-ip/<ip>/visible-ip`) and `vif-route-qubes` -> `vif-qubes-nat.sh:77` interpolates **unquoted** inside `netns nft "table netdev antispoof { ... ip saddr $appvm_ip ... }"`.

### Live Qubes OS 4.3.2 (`latest + security-testing`) Verification

Confirmed directly on the running Qubes OS 4.3.2 `dom0` lab (2026-11-30):

```text
# 1. Live dom0 policy grants unrestricted tag/feature/property Set to paranoid restore DispVM:
$ nl -ba /etc/qubes/policy.d/85-admin-backup-restore.policy | sed -n '15,18p'
    15  admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    16  admin.vm.firewall.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    17  admin.vm.property.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
    18  admin.vm.tag.Set                *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0

# 2. Live dom0 accepts an arbitrary nftables injection payload in net.fake-ip with zero error:
$ qvm-features vault net.fake-ip '10.0.0.1 accept; } #' && echo ACCEPTED_PAYLOAD=$(qvm-features vault net.fake-ip)
ACCEPTED_PAYLOAD=10.0.0.1 accept; } #
$ qvm-features -D vault net.fake-ip
```

### Am I affected? (Safe `dom0` self-check)

```bash
# Check 1: Are any restored qubes unexpectedly carrying backup-restore-mgmt or invalid net.fake-ip?
qvm-ls --tags | grep -E 'backup-restore-mgmt|backup-restore-storage'
qvm-ls --raw-list | while read -r vm; do
  val=$(qvm-features "$vm" net.fake-ip 2>/dev/null || true)
  [ -n "$val" ] && echo "$vm: net.fake-ip=$val"
done

# Check 2: Does your dom0 net.py have the dead event handler name?
grep -n 'feature-pre-set:net.fake-ip' /usr/lib/python3.*/site-packages/qubes/vm/mix/net.py
```

If Check 2 prints `@qubes.events.handler("feature-pre-set:net.fake-ip")` (without `domain-`), your system is affected.

### Immediate Workaround & Fix

See [Workaround #3 in `advisories/WORKAROUNDS.md`](../WORKAROUNDS.md#3-paranoid-backup-restore-leftover-tags-and-duplicate-ip-h05b-02-and-h05b-01) for the drop-in `/etc/qubes/policy.d/30-hardened-backup-restore.policy` rule set you can deploy today without patching RPMs.

Permanent fixes in this repository:
- [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch): Denies privileged tags (`backup-restore-*`, `anon-gateway`, `whonix-updatevm`), sensitive features (`internal`, `whonix-*`, `net.fake-*`), and dangerous properties (`autostart`, `virt_mode`, `kernel`, `provides_network`) in `85-admin-backup-restore.policy`, and fixes all 5 dead handlers in `qubes/vm/mix/net.py` to `domain-feature-pre-set:*` / `domain-feature-set:*` with strict `ipaddress.IPv4Address` validation.
- [`patches/qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch): Strips `backup-restore-mgmt` and `backup-restore-storage` from restored qubes in `qubesadmin/backup/dispvm.py:finalize_tags()`.
- [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch): Validates `appvm_ip` and `appvm_gw_ip` against a strict IPv4 regex in `network/vif-route-qubes` before sourcing `vif-qubes-nat.sh`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

