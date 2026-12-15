# EXP-U63 finding 02: a disposable created from a running disposable template with a deferred change gets a TemplateVM as its active template, and qubesd then fails to start (independent live re-run of EXP-U36-02)

Verdict: **confirmed** on current `main`, both trigger paths separately. Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0), plus source reading. Kind: reliability bug, no security impact shown (`bug`; EXP-U36: bug:mid; GPT 6.3 Astra and Gemini 4 Neon reads: bug:high). Non-security, so it stays a tracker note (user decision, 14 Dec); no queue item.

## What breaks

After an administrator changes the template of a running disposable template (deferred until it shuts down), the next disposable created from it gets the disposable template's old TemplateVM as its own `active_template`. Its start fails, the failed disposable stays in `qubes.xml`, and the next qubesd start fails until that one property is removed by hand. On a system with preloaded disposables the bad entry is written in the background as soon as any qube uses its `@dispvm`, which the default policy allows without a prompt.

## Mechanism (source, fb2b66d8)

`DispVM.__init__` copies the disposable template's properties whose `clone` flag is set, except `template`, and only where the new disposable still has the default (`qubes/vm/dispvm.py:422-439`). `clone_properties()` copies stored values with `_property_init()` (`qubes/__init__.py:773-789`), so `DispVM`'s `_setter_template` (`dispvm.py:86-93`), which requires `template_for_dispvms`, is not run. `active_template` has the default `clone` flag in `AppVM` (`appvm.py:124-130`) and `DispVM` (`dispvm.py:280-286`). While the disposable template runs with a deferred change, its `active_template` is explicitly set to its old TemplateVM (`appvm.py:61-76`), and that value is copied.

## Live results (this lane's scripts)

| Run | Result | Log |
|---|---|---|
| Path 1, unmodified: `dvm-a` running, template changed to `debian-13-xfce`, then `qvm-run --dispvm=dvm-a` | `disp2054` created; start failed with `AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'` (`dispvm.py:1199`); cleanup failed with `AttributeError: ... 'get_feat_preload'` (`dispvm.py:1144`); `qubes.xml` kept `disp2054` with `<property name="active_template">fedora-44-xfce</property>`; `systemctl restart qubesd` hit the restart limit (`QubesPropertyValueError: template for disposable must have template_for_dispvms=True`, `NRestarts=5`, `ActiveState=failed`) until the property was removed | `30` |
| Path 2, unmodified: `dvm-b` with `preload-dispvm-max=1` and one preload waiting, running with a deferred change; `work` (default_dispvm `dvm-b`) calls `qrexec-client-vm @dispvm qubes.VMShell` | the call was served by the preload (`ID=fedora`, rc 0); qubesd's background refill created `disp408` and failed in `mark_preload()` (`AttributeError: ... 'get_feat_preload'`, `dispvm.py:1053`); `disp408` stayed halted in `qubes.xml` with the same invalid property; qubesd then failed to start the same way | `31` |
| Path 1, test-only `clone=False` on both `active_template` definitions (diff in log `32`) | the disposable started and answered; no invalid entry; qubesd restarted cleanly (`NRestarts=0`) | `33` |
| Follow-up on the fixed code | the new disposable `disp6259` had the default `active_template` (`dvm-a`), root `vm-debian-13-xfce-root` (the **deferred** template's root) and private `vm-dvm-a-private`, while `dvm-a` itself still ran on `vm-fedora-44-xfce-root` | `36` |
| Path 1 after restoring the original files (`rpm -V` back to the baseline, log `34`) | failure again (`disp1897`, invalid property, qubesd failed until recovery) | `35` |

Each failure was recovered by removing the one invalid property from `qubes.xml` (the disposable template's own `active_template` is the expected deferral and was kept), starting qubesd and removing the leftover disposable.

## Differences from EXP-U36 and EXP-U36-ver

- Matches: both triggers, the two `AttributeError`s, the invalid property in `qubes.xml`, the failed qubesd start, the recovery by editing `qubes.xml`.
- Narrows: on the preload path the refill fails earlier than EXP-U36 described, in `mark_preload()` right after creation (`dispvm.py:1053`), before any start. Each path was tested on its own, after a clean qubesd restart (EXP-U36-ver noted it had tested only the combined state).
- Adds: a three-arm test of the PATCH-SPEC fix. It also shows that the PATCH-SPEC's expectation is wrong in one respect: with `clone=False`, a disposable created during the pending change boots the **new** template's root (Debian), not the root the running disposable template still uses (Fedora). Whether that is intended is a question for the maintainer (PATCH-SPEC addendum).
- R4.3: not affected in the code, which refuses a template change on a running qube (`release4.3` `appvm.py:131-139`); not run.

## Tracker note

Non-security reliability bug; a user report was not found (search in SUMMARY.md), so it stays in the tracker under the 14 Dec decision, with the PATCH-SPEC addendum for a later fix.
