# A disposable started while its disposable template runs with a pending template change stops qubesd from starting

On Qubes OS 4.4 (development), a disposable fails to start if its running disposable template has a pending template change. The failed disposable stays in `qubes.xml` with the old TemplateVM as its `active_template`. qubesd can't load the file, so restarting qubesd fails until someone repairs the entry by hand. The automatic refill after a preloaded disposable is used breaks the same way.

When an administrator changes a running disposable template's template, Qubes OS 4.4 defers the change until shutdown. Every disposable request before then hits the bug. Qubes OS 4.3 refuses the template change while the qube runs ([appvm.py on `release4.3`][r43]).

The tests showed no security impact. Only dom0, or a management qube allowed to change properties, can make the template change. After it, a qube whose disposables come from that disposable template can trigger the failure, for example by opening a link in a disposable. The result is lost management after the next qubesd restart. No qube gained access to another.

## Result

| Run | How the disposable was requested | Start | Left in `qubes.xml` | qubesd restart |
|---|---|---|---|---|
| Second | a preloaded disposable was used, so qubesd started a refill | the refill failed | `disp1057` with `active_template` `fedora-44-xfce` | failed, with both entries in place |
| Second | `qvm-run --dispvm` | failed | `disp1772` with `active_template` `fedora-44-xfce` | (same restart) |
| First | `qvm-run --dispvm`, twice | failed | two entries of the same kind | failed five times |

Both first-run controls worked before the change: a disposable from the halted disposable template and one from it running with no change pending. Both runs had to repair `qubes.xml` before qubesd started again. The first run deleted the two `active_template` lines, and the second removed the two entries.

## The decisive lines

From [the second run](logs/verification/f02.log): The change stays pending in lines 26-30, and the direct request fails in lines 95 and 187. The new entry keeps the TemplateVM in line 148, and qubesd can't load the file or restart in lines 241-245.

```text
$ qvm-start ver-dvm-tpl  [rc=0]
$ qvm-prefs ver-dvm-tpl template debian-13-xfce  [rc=0]
$ qvm-prefs ver-dvm-tpl template; qvm-prefs ver-dvm-tpl active_template  [rc=0]
  OUT: debian-13-xfce
  OUT: fedora-44-xfce
[...]
$ qvm-run -p --dispvm=ver-dvm-tpl 'echo DIRECT_SPAWN'  [rc=1]
[...]
  OUT: Dec 14 19:59:17 dom0 qubesd[1992]: AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'
[...]
  OUT: 296:        <property name="active_template">fedora-44-xfce</property>
[...]
  ERR: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True

>>> VERIFY systemctl restart qubesd fails on persisted qubes.xml:
$ systemctl restart qubesd  [rc=1]
  ERR: Job for qubesd.service failed because the control process exited with error code.
```

The refill path is in lines 33-84 of the same log. The preloaded disposable answers, and the refill keeps the TemplateVM as its `active_template` in line 46. The refill then fails in line 84, because a TemplateVM has no `get_feat_preload`.

## Cause

The copy is inferred from `main` [fb2b66d8][main]. The traces show the failure, not the copy. A new disposable copies the clonable properties of its disposable template, except `template` ([dispvm.py, lines 425-439][clone]). While the disposable template runs with a pending change, its `active_template` is set to its old TemplateVM, so the disposable copies that value. The copy stores it directly, without the property's setter ([__init__.py, line 785][init]). That setter allows only a disposable template, and it runs when qubesd loads `qubes.xml` ([dispvm.py, lines 86-94][setter]).

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine with `qubes-core-dom0` 4.4.1-1.96, from the 14 December 2026 image. The installed files involved here match qubes-core-admin `main` at e4f81ba1, and they are unchanged on `main` at fb2b66d8. KSM was on in the host and off in dom0, and no result depends on timing or memory. The [lab record][lab] has the versions, hashes and times of both runs.

## How to reproduce

Run this only on a test system: afterwards qubesd doesn't start until you repair `qubes.xml`. In dom0:

```sh
cp /var/lib/qubes/qubes.xml /root/qubes.xml.bak
qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True dvm-test
qvm-start dvm-test
qvm-prefs dvm-test template debian-13-xfce
qvm-run -p --dispvm=dvm-test 'echo test'
grep -n active_template /var/lib/qubes/qubes.xml
systemctl restart qubesd
```

The `qvm-run` call fails. The new disposable's entry gets an `active_template` line naming `fedora-44-xfce`, and the restart fails. To repair, delete that line in each new disposable's entry or put the backup back. Then run `systemctl reset-failed qubesd; systemctl start qubesd`. For the refill path, run `qvm-features dvm-test preload-dispvm-max 1` while the disposable template is halted. Wait for the preloaded disposable, then use it after the template change.

## The first run

[d3_dvm_running.py.log](logs/first-run/d3_dvm_running.py.log) has the two controls and the failed request. [d3b_leftover.py.log](logs/first-run/d3b_leftover.py.log) has a second request, and a restart with only these direct-request entries in `qubes.xml`: qubesd failed five starts in a row (lines 73-123). [d3c_recover.log](logs/first-run/d3c_recover.log) shows the repair: with the two `active_template` lines deleted, qubesd started. Section 4b of [p1_preload_main.py.log](logs/first-run/p1_preload_main.py.log) hit the bug through the refill of a preloaded disposable. The [audit notes][audit] list the passing preload checks in that log.

## Not covered

- The refill path alone across a restart. The first run removed its refill entry before any restart, and the second run restarted qubesd with entries from both paths in place.
- Qubes OS 4.3.
- Real hardware.
- A fix.

## Files

- [logs/verification/f02.log](logs/verification/f02.log): the second run.
- [logs/first-run/](logs/first-run/): the first run.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[main]: https://github.com/QubesOS/qubes-core-admin/tree/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[clone]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L425-L439
[init]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/__init__.py#L785
[setter]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L86-L94
[r43]: https://github.com/QubesOS/qubes-core-admin/blob/d092db8bd99f77b08eefa6e63e39b3313c26db34/qubes/vm/appvm.py#L131-L139
[lab]: ../QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md
[audit]: ../../docs/audits/exp-u36-2026-12-14.md

Nothing on this page was checked by hand.

Models used: the finding by Claude Fable 5.2 for the direct request and by Gemini 4 Carbon for the refill path, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
