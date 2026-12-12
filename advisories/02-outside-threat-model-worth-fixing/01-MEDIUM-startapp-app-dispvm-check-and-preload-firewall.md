# Preloaded disposables can keep an old firewall; long app IDs skip "Open in DisposableVM"

> **Upstream (checked 12 December 2026):** [`#11372`](https://github.com/QubesOS/qubes-issues/issues/11372) (open); [`QubesOS/qubes-core-admin#1015`](https://github.com/QubesOS/qubes-core-admin/pull/1015) (open); `QubesOS/qubes-issues#10525` (closed, filed by mfc, related upstream request).

> **Second review pass (30 November 2026): moved out of the Qubes threat-model folder.** `qubes.StartApp` (XSW-05): the check fails only for `.desktop` app IDs longer than 37 characters (no default template ships one, though **opt-in Flatpak and reverse-DNS apps** such as `io.gitlab.librewolf-community.librewolf` are genuinely affected and silently bypass user-configured `service.app-dispvm.<app>` isolation). Preloaded disposables (XSW-06): shown live ([trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)): 2 of 2 disposables preloaded before the template's firewall was tightened still reached the network. On fresh Qubes OS 4.3 installs with `>= ~15 GiB` RAM, preloading (`preload-dispvm-max=1`, or `2` at `>= 32 GiB`) is enabled **by default**; it stays outside the threat model because it needs a dom0 settings change and an attacker cannot trigger it (see [Advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) for proactive refresh and wrong `audiovm-dom0`/`guivm-dom0` DispVM tags). **The workaround in WORKAROUNDS.md section 8 was wrong and has been corrected.** Decisions and evidence for each claim: [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md).

## Status after the second review pass

| | |
|---|---|
| **Severity** | MEDIUM for the preloaded disposables (XSW-06), the highest rating a reviewer gave; LOW and no security impact demonstrated for `qubes.StartApp` (XSW-05). The first pass rated this HIGH. |
| **Qubes threat model** | Outside. The preloaded-disposable gap needs a dom0 settings change (tightening the disposable template's firewall or tags), affects only the 1 or 2 disposables preloaded before it, and an attacker cannot trigger it. Both completed placement reviews after live [Trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt) voted **keep in folder `02`** ([`claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md), [`gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md)): stock `qubes-core-dom0` 4.3.53 already discards waiting preloads when the template's `netvm` changes (upstream's fix for `QubesOS/qubes-issues#10525`, shipped as an ordinary update in 4.3.40 without a bulletin); this project's `11319` fix on its own already makes a temporary rule expire on a waiting (paused) preload; and `P6-2` is a self-healing lag of the 1 (or 2) waiting disposables after a `dom0` tightening, not a standing default gap that a qube can use at will like QSB-047. The closest upstream precedent is that `netvm` case (`#10525`), which upstream handled as an ordinary feature fix. The `qubes.StartApp` check fails only for app IDs longer than 37 characters, which no default template ships. |
| **Closest official Qubes bulletins** | Preloaded disposables: [QSB-047](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt) ("Insecure default DisposableVM networking configuration"). Its fix concerned only `netvm` settings and noted that users must adjust the disposable template's firewall themselves; waiting preloads miss changes to that firewall made after they were started (they do not ignore it). QSB-047 was a standing gap in the default setup that a qube could use at will; this is a one-time lag of the 1 or 2 waiting disposables after a `dom0` change. `qubes.StartApp`: [QSB-104](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-104-2024.txt) (a file opened in the qube that holds it when the user meant to copy or move it to another qube), but here only app IDs longer than 37 characters are affected and no default template ships one. |
| **How it was shown** | XSW-06 live on Qubes OS 4.3.2: 2 of 2 disposables preloaded before the change reached the test server, and a disposable made after it was blocked ([trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). XSW-05: test harness only. |
| **Reviews** | XSW-05: both reviewers placed it outside the threat model (LOW). XSW-06: the Claude lane placed it outside the threat model (LOW), and Gemini downgraded it to MEDIUM. The ledger moved both out of the threat-model folder: rows XSW-05 and XSW-06 in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md). After live Trace 41 (5–6 December 2026), new placement reviews by [`claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md) and [`gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md) both kept XSW-06 (`P6-2`) here. |
| **Fix** | [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) discards preloaded disposables whose firewall or tags are out of date; [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) compares the app ID as bytes. Both were rebuilt and re-tested in the second pass. **Newer, strict-`git am`-verified successors (5 December 2026):** preloaded disposables — commit 1 of [`p6-qubesd-net-whonix/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch), which replaces commit 2/4 of `qubes-core-admin.patch` and also handles GUI/audio-qube settings and expiring rules (Fable + Gemini reviewed; unit tests, and live on stock 4.3.53 (adapted: one `firewall.py` hunk left out, see Advisory 49) in [Trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt); [Advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)); `qubes.StartApp` — commit 11/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) (identical `git patch-id` to commit 12/13 of `qubes-core-agent-linux.patch`). |
| **Workaround** | [WORKAROUNDS.md, section 10](../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids), corrected after a live test |

## First-pass text, superseded, kept for the record

> The text below is the first-pass advisory as published before the second review pass. Its ratings, threat-model placement, proof claims and patch descriptions are out of date. Where it disagrees with the status above, the status above is correct.

### First-pass title: Silent Bypass of "Open in DisposableVM" (`qubes.StartApp`) & Stale Preloaded DispVM Firewalls

| | |
|---|---|
| **Severity** | **HIGH** |
| **Qubes Threat-Model Scope** | **In Qubes Threat Model** (silent bypass of configured Disposable VM sandboxing and `qvm-firewall` restrictions on Disposable VMs) |
| **How It Was Proven** | **Live-verified on fully updated Qubes OS 4.3.2 (`latest + security-testing`) `personal` VM & `dom0`** + behavioral `pytest` regression tests (`5/5 PASS`) |
| **Interacting Packages** | `qubes-core-admin`, `qubes-core-qubesdb`, `qubes-core-agent-linux` |
| **Verified Fix** | [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch), [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch) |

### Plain-English summary

Two cross-package bugs silently disable Disposable VM isolation that the user explicitly configured:

1. **`service.app-dispvm.<app>` silently fails open for every application whose `.desktop` ID is longer than 37 characters (`XSW-05`):**
   Qubes OS lets users force files and links opened inside sensitive apps (such as email clients, browsers, or Flatpaks) to open automatically in a Disposable VM by setting `qvm-features <vm> service.app-dispvm.<app_id> 1`. Because QubesDB keys are capped at 64 characters, `dom0` (`qubes/ext/services.py:79`) stores long app names under `/hash-app-dispvm/<sha256>`. Inside the guest qube, `/etc/qubes-rpc/qubes.StartApp:24` checks:
   ```python
   if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:
   ```
   However, `qubesdb.QubesDB().read()` returns **`bytes`** (`qubes-core-qubesdb/python/qubesdb.c:104`), while `arg` is a Python **`str`**. In Python 3, `b"..." == "..."` is **always `False`**. Short app IDs (`<= 37` chars) only kept working because of a legacy fallback on lines 27–31. Every reverse-DNS/Flatpak `.desktop` ID longer than 37 characters (for example, `io.gitlab.librewolf-community.librewolf` — 39 chars) silently skips `XDG_DATA_DIRS='/usr/share/qubes/xdg-override'` and opens untrusted files/links **directly inside the parent AppVM (`personal` / `work` / `vault`)**.

2. **Preloaded Disposable VMs (`preload-dispvm`) ignore `qvm-firewall` and tag changes on their DispVM template (`XSW-06`):**
   When `preload-dispvm-max >= 1` is enabled (new in Qubes 4.3), `dom0` starts paused Disposable VMs ahead of time and pushes their initial firewall rules to `sys-firewall`. `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:574-612`) checks volume size, `ephemeral-storage`, volume outdatedness, and `property_dict()`, but **never compares `firewall.rules` or `tags`** against the DispVM template. If a user tightens `qvm-firewall default-dvm` (for example, blocking network access before opening a suspicious attachment) or updates qrexec policy tags on `default-dvm`, the next preloaded DispVM launches with the **old unrestricted firewall rules and old policy tags**.

### Live Qubes OS 4.3.2 (`latest + security-testing`) Verification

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

### Am I affected? (Safe self-check)

```bash
# In any AppVM or TemplateVM:
grep -n 'hash-app-dispvm' /etc/qubes-rpc/qubes.StartApp
# Affected if line 24 reads `== arg:` instead of `== arg.encode():`

# In dom0 (check if preloaded DispVMs are active):
qvm-features dom0 preload-dispvm-max
```

### Immediate Workaround & Fix

- See [Workaround #10 in `advisories/WORKAROUNDS.md`](../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids).
- Permanent fixes:
  - [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch): Compares against `arg.encode()` in `qubes-rpc/qubes.StartApp:24` (proven by `test_xsw05_startapp_long_desktop_id_sets_xdg_override_with_bytes_qubesdb`).
  - [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch): Extends `DispVM.is_preload_outdated()` to detect `firewall.rules` and non-internal `tags` drift against `appvm` (proven by `test_xsw06_preload_dispvm_detects_outdated_firewall_and_tags`).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A2 (memory-safe Python 3 / Admin API / Pillow PNG logic — `PC_CONTROLLED = 0` on tested paths and `0` command executions both pre-fix and post-fix)
- **What the proof shows:** In plain English: these `qubesd`, disposable-firewall, backup-restore, `qmemman`, and app-icon bugs live in Python 3 logic and XML/tag state, so they do not perform native memory writes on the tested Python/shell paths (`PC_CONTROLLED = 0` observed) or hijack `RIP`. `py_ast_boundary_check.py` across all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC) confirms **`0` `ctypes` pointer writes, `0` `eval`/`exec`/`compile`, `0` `pickle`/`marshal`, and `0` guest-interpolated `shell=True` calls**, while obscure-mechanism checks ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M10`/`M11`) confirm Jinja2 `autoescape=True` SSTI immunity, `lxml` external-entity (`XXE`) rejection, and `.bashrc`/`/proc/self/mem` symlink rejection in `appicons_create` (`13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0` pre & post).
- **Proof artifacts & recorded trace:** [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md) (JSON verdict: [`lane-13-core-admin-restore-dispvm.json`](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
  ```

