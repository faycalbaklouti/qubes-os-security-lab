# <a name="preloaded-disposables-can-keep-an-old-firewall-long-app-ids-skip-open-in-disposablevm"></a>Preloaded disposables can keep an old firewall, and long app IDs skip the disposable setting

A disposable that dom0 preloaded keeps its old firewall and tags when you later tighten them on its disposable template. The "open in a disposable" setting also silently does nothing for apps whose ID is longer than 37 characters. If you tighten a disposable template, replace the waiting disposables with the commands in [WORKAROUNDS.md, section 10][wa10].

This audit reports the preloaded-disposable item upstream as a security issue: its issue and pull request have carried the tag `[sec:mid]` since 14 December 2026. No maintainer has answered either yet. The attacker is untrusted content opened in such a disposable, and what it gains is the network that the user had just blocked in the firewall of the disposable template. Two things must hold first: preloading is on, which initial setup enables on machines with about 15 GiB of RAM or more, and the firewall was changed while the disposable waited. On Qubes OS 4.3.2 two disposables were preloaded before such a change, and both still reached a test server ([trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)).

The second review pass had placed this page outside the Qubes threat model on 30 November 2026, because the gap needs a settings change in dom0. After a later live test, two placement reviews kept it here on 5 to 6 December, before the upstream tag. The path also keeps existing links working.

The app-ID item is not a security vulnerability under the Qubes threat model: the check fails only for IDs that no default template ships. It is still worth fixing because it silently drops a restriction the user asked for.

| <a name="status-after-the-second-review-pass"></a>Status | 15 December 2026 |
|---|---|
| Severity | MEDIUM for the preloaded disposables, LOW for the app IDs |
| Threat model | Placed outside on 30 November 2026. The upstream report of this audit tags the preload item `[sec:mid]`. |
| Shown by | Preloaded disposables: live on Qubes OS 4.3.2, stock and with pull request #1015 backported to 4.3.53. App IDs: test harness only. |
| Upstream | An issue and a pull request for the preloaded disposables, both open, both tagged `[sec:mid]` |
| Fix | Patches for both parts, see [Fix](#fix) |
| Workaround | [WORKAROUNDS.md, section 10][wa10] |

## What breaks

### Preloaded disposables keep the firewall they started with

On fresh Qubes OS 4.3 installs with about 15 GiB of RAM or more, preloading is enabled by default. On those installs `preload-dispvm-max` is 1, or 2 with 32 GiB or more. dom0 then keeps one or two disposables started and waiting. If you tighten the firewall or the tags of their disposable template while they wait, they miss the change. A disposable made after the change gets the new settings.

### Long app IDs skip the disposable setting

With `service.app-dispvm.<app>` you tell Qubes OS to open files and links from one app in a disposable. The check for it in `qubes.StartApp` fails only for `.desktop` app IDs longer than 37 characters. No default template ships such an app. Opt-in Flatpak and reverse-DNS apps such as `io.gitlab.librewolf-community.librewolf` are affected: for them the setting is silently bypassed.

## <a name="why-this-is-outside-the-threat-model"></a>Why the second review pass placed this outside the threat model

The second review pass gave weight to what the gap needs: a dom0 settings change that tightens the firewall or the tags of the disposable template. The stale state affects only the 1 or 2 disposables preloaded before that change, and an attacker cannot bring it about. Preloading is on by default on the installs named above, but the dom0 change is still needed. The upstream report weighs the other side: once the state is stale, untrusted content in such a disposable reaches a network the user had just blocked.

MEDIUM is the highest rating a reviewer gave the preloaded disposables. The app-ID bug is LOW, and no security impact was demonstrated for it. After a later live test (Trace 41, 5 to 6 December 2026), two new placement reviews both voted to keep the preloaded-disposable finding in this folder.

The closest official bulletin is [QSB-047](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-047-2019.txt) ("Insecure default DisposableVM networking configuration"). Its fix concerned only `netvm` settings and noted that users must adjust the disposable template's firewall themselves. QSB-047 was a standing gap in the default setup that a qube could use at will. Here, waiting preloads miss changes to that firewall made after they were started (they do not ignore it).

The closest upstream precedent is the `netvm` case, [qubes-issues#10525](https://github.com/QubesOS/qubes-issues/issues/10525), which upstream handled as an ordinary feature fix. Stock `qubes-core-dom0` 4.3.53 already discards waiting preloads when the template's `netvm` changes. That fix shipped as an ordinary update in 4.3.40 without a bulletin. The fix of this audit for expiring firewall rules, issue [qubes-issues#11319](https://github.com/QubesOS/qubes-issues/issues/11319), on its own already makes a temporary rule expire on a waiting, paused preload.

For `qubes.StartApp` the closest bulletin is [QSB-104](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-104-2024.txt). There, a file was opened in the qube that holds it when the user meant to copy or move it to another qube. Here only app IDs longer than 37 characters are affected, and no default template ships one.

[Advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) covers the proactive refresh and the wrong `audiovm-dom0` and `guivm-dom0` tags of disposables.

## How it was shown

The preloaded-disposable part was shown live on Qubes OS 4.3.2 ([trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt)). After the only rule of the template was set to `drop`, both disposables preloaded before the change still reached the test server. A disposable made after the change was blocked. These are lines 168, 199 and 218 of the trace:

```text
RESULT xsw06-req1: answered by disp4710, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 13
RESULT xsw06-req2: answered by disp4311, HTTP=200, listener hit: yes (1), sys-net tcpdump lines: 12
RESULT xsw06-req3: answered by disp7143, HTTP=000, listener hit: no (0), sys-net tcpdump lines: 1
```

The app-ID part was shown in a test harness only.

## Fix

Upstream has the preloaded-disposable part as issue [qubes-issues#11372][i11372] and pull request [qubes-core-admin#1015][pr1015], both open. The pull request was tested live on a Qubes OS 4.3.2 install in a virtual machine, as a backport to the 4.3 branch. After the template got a `drop` rule, a stale preloaded disposable could still ping out with the stock 4.3.53 package: 3 of 3 pings got replies. With the backport, the preload was replaced by one with the new rules, and none of its pings got through ([proof](../../proofs/QubesOS__qubes-core-admin__1015/README.md)). The related upstream request [qubes-issues#10525](https://github.com/QubesOS/qubes-issues/issues/10525), filed by mfc, is closed.

### Preloaded disposables

Commit 2 of the 4 in [`patches/qubes-core-admin.patch`](../../patches/qubes-core-admin.patch), `db6711c`, discards preloaded disposables whose firewall or tags are out of date. It was rebuilt and re-tested in the second review pass.

A newer successor was verified with strict `git am` on 5 December 2026. It is commit 1 of [`p6-qubesd-net-whonix/qubes-core-admin-main.patch`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch) / [`-r43`](../../patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-r43.patch). It replaces commit 2/4 of `qubes-core-admin.patch` and also handles interface-qube and audio-qube settings and expiring rules. It has unit tests, and it ran live on stock 4.3.53 in [Trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt) (adapted: one `firewall.py` hunk left out, see [Advisory 49](49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md)).

### `qubes.StartApp`

Commit 12 of the 13 in [`patches/qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch), `0d0349d`, compares the app ID as bytes. It was rebuilt and re-tested in the second review pass.

The same change was verified with strict `git am` on 5 December 2026. It is commit 11/12 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch). It has an identical `git patch-id` to commit 12/13 of `qubes-core-agent-linux.patch`.

## Workaround

[WORKAROUNDS.md, section 10][wa10] has the self-check for both parts and the commands that replace waiting disposables after you tighten a template.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether a qube could take over the instruction pointer (`RIP`) of a program in this code, or make it run a command. No tested case did either, before or after the fix (`PC_CONTROLLED = 0` observed). That code is Python 3 logic with XML and tag state, and on the tested Python and shell paths it does no native memory writes. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers the Python code of `qubesd` and the disposable-firewall, backup-restore, memory-manager and app-icon code, which several pages share.

`py_ast_boundary_check.py` scanned all 14 primary modules (`11,532` LOC) and 16 companion modules (`12,300` LOC). It found `0` `ctypes` pointer writes and `0` `eval`/`exec`/`compile`. It also found `0` `pickle`/`marshal` and `0` guest-interpolated `shell=True` calls.

In the mechanism checks `M10`/`M11` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), no tested template input executed code with Jinja2 `autoescape=True` (SSTI), and `lxml` rejected the tested external entities (`XXE`). In those tests `appicons_create` also rejected `.bashrc` and `/proc/self/mem` symlinks.

All `13/13` adversarial `pytest` suites pass with `0` command executions and `PC_CONTROLLED = 0`, before and after the fix.

The proof index files this result as Class A2 (memory-safe Python 3, Admin API and Pillow PNG logic): `PC_CONTROLLED = 0` on tested paths and `0` command executions, both before and after the fix.

The proof is [`lane-13-core-admin-restore-dispvm.md`](../../verification/pc-control-proofs/proofs/lane-13-core-admin-restore-dispvm.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-13-core-admin-restore-dispvm.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-13-core-admin-restore-dispvm/tests/run_test.py
```

</details>

## Corrections to this page

| Date | Correction |
|---|---|
| 30 November 2026 | The second review pass moved this page out of the Qubes threat-model folder. The first pass had rated it HIGH and inside the threat model. |
| 30 November 2026 | The workaround, then section 8 of WORKAROUNDS.md, was wrong and has been corrected after a live test. |

## Review records

<details>
<summary>Second-pass ratings and the two placement reviews (links)</summary>

The decisions and the evidence for each claim are in the [second-pass ledger](../../verification/adversarial-review/07-second-pass-hostile-review.md), rows XSW-05 (`qubes.StartApp`) and XSW-06 (preloaded disposables).

XSW-05: both reviewers placed it outside the threat model (LOW). XSW-06: the Claude reviewer placed it outside the threat model (LOW), and Gemini downgraded it to MEDIUM. The ledger moved both out of the threat-model folder. The newer preloaded-disposable patch was reviewed by Fable and Gemini.

The placement reviews after Trace 41 are by [`claude-fable-5-2`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p6-2-preload-placement-review.md) and [`gemini-4-carbon`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p6-2-preload-placement-review.md). Both voted **keep in folder `02`** for XSW-06 (`P6-2`).

</details>

## First-pass text, superseded, kept for the record

<details>
<summary>The advisory as first published, before the second review pass. Its ratings, placement, proof claims and patch descriptions are out of date. Where it disagrees with the page above, the page above is correct.</summary>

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

</details>

[wa10]: ../WORKAROUNDS.md#10-preloaded-disposables-keeping-old-firewall-and-qubesstartapp-long-app-ids
[i11372]: https://github.com/QubesOS/qubes-issues/issues/11372
[pr1015]: https://github.com/QubesOS/qubes-core-admin/pull/1015

Models used: review by Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
