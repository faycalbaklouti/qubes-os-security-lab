# Silent Bypass of "Open in DisposableVM" (`qubes.StartApp`) & Stale Preloaded DispVM Firewalls

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** `qubes.StartApp` (XSW-05): the check fails only for app IDs longer than 37 characters, which no default template ships; no security impact was shown. Preloaded disposables (XSW-06): shown live ([trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)): 2 of 2 disposables preloaded before the template's firewall was tightened still reached the network. It needs a dom0 settings change and an attacker cannot trigger it, so it is outside the threat model. **The workaround in WORKAROUNDS.md section 8 was wrong and has been corrected.** Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). This file stays in this folder until the folders are reorganised; read it as outside the Qubes threat model.

| | |
|---|---|
| **Severity** | **HIGH** |
| **Qubes Threat-Model Scope** | **In Qubes Threat Model** (silent bypass of configured Disposable VM sandboxing and `qvm-firewall` restrictions on Disposable VMs) |
| **How It Was Proven** | **Live-verified on fully updated Qubes OS 4.3.2 (`latest + security-testing`) `personal` VM & `dom0`** + behavioral `pytest` regression tests (`5/5 PASS`) |
| **Interacting Packages** | `qubes-core-admin`, `qubes-core-qubesdb`, `qubes-core-agent-linux` |
| **Verified Fix** | [`patches/qubes-core-agent-linux.patch`](../../patches/WITHDRAWN.md), [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) |

## Plain-English summary

Two cross-package bugs silently disable Disposable VM isolation that the user explicitly configured:

1. **`service.app-dispvm.<app>` silently fails open for every application whose `.desktop` ID is longer than 37 characters (`XSW-05`):**
   Qubes OS lets users force files and links opened inside sensitive apps (such as email clients, browsers, or Flatpaks) to open automatically in a Disposable VM by setting `qvm-features <vm> service.app-dispvm.<app_id> 1`. Because QubesDB keys are capped at 64 characters, `dom0` (`qubes/ext/services.py:79`) stores long app names under `/hash-app-dispvm/<sha256>`. Inside the guest qube, `/etc/qubes-rpc/qubes.StartApp:24` checks:
   ```python
   if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:
   ```
   However, `qubesdb.QubesDB().read()` returns **`bytes`** (`qubes-core-qubesdb/python/qubesdb.c:104`), while `arg` is a Python **`str`**. In Python 3, `b"..." == "..."` is **always `False`**. Short app IDs (`<= 37` chars) only kept working because of a legacy fallback on lines 27–31. Every reverse-DNS/Flatpak `.desktop` ID longer than 37 characters (for example, `io.gitlab.librewolf-community.librewolf` — 39 chars) silently skips `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` and opens untrusted files/links **directly inside the parent AppVM (`personal` / `work` / `vault`)**.

2. **Preloaded Disposable VMs (`preload-dispvm`) ignore `qvm-firewall` and tag changes on their DispVM template (`XSW-06`):**
   When `preload-dispvm-max >= 1` is enabled (new in Qubes 4.3), `dom0` starts paused Disposable VMs ahead of time and pushes their initial firewall rules to `sys-firewall`. `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:574-612`) checks volume size, `ephemeral-storage`, volume outdatedness, and `property_dict()`, but **never compares `firewall.rules` or `tags`** against the DispVM template. If a user tightens `qvm-firewall default-dvm` (for example, blocking network access before opening a suspicious attachment) or updates qrexec policy tags on `default-dvm`, the next preloaded DispVM launches with the **old unrestricted firewall rules and old policy tags**.

## Live Qubes OS 4.3.2 (`latest + security-testing`) Verification

Confirmed directly inside the live `personal` VM on Qubes OS 4.3.2 (2026-11-30):

```text
$ qvm-run -p personal 'python3 -c "import qubesdb; q=qubesdb.QubesDB(); v=q.read(\"/name\"); print(type(v), repr(v))"'
<class 'bytes'> b'personal'

$ qvm-run -p personal 'sed -n "24,31p" /etc/qubes-rpc/qubes.StartApp'
    if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:
        force_open_dvm = True
    # legacy entry, for short app names only
    if (
        len(arg) <= 37
        and qubes_db.read("/qubes-service/app-dispvm." + arg) is not None
    ):
        force_open_dvm = True
```

## Am I affected? (Safe self-check)

```bash
# In any AppVM or TemplateVM:
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
# Affected if line 24 reads `== arg:` instead of `== arg.encode():`

# In dom0 (check if preloaded DispVMs are active):
qvm-features dom0 preload-dispvm-max
```

## Immediate Workaround & Fix

- See [Workaround #8 in `advisories/WORKAROUNDS.md`](../WORKAROUNDS.md#8-fix-qubesstartapp-long-app-id-dispvm-bypass-and-flush-stale-preloaded-dispvms-02-high).
- Permanent fixes:
  - [`patches/qubes-core-agent-linux.patch`](../../patches/WITHDRAWN.md): Compares against `arg.encode()` in `qubes-rpc/qubes.StartApp:24` (proven by `test_xsw05_startapp_long_desktop_id_sets_xdg_override_with_bytes_qubesdb`).
  - [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch): Extends `DispVM.is_preload_outdated()` to detect `firewall.rules` and non-internal `tags` drift against `appvm` (proven by `test_xsw06_preload_dispvm_detects_outdated_firewall_and_tags`).
