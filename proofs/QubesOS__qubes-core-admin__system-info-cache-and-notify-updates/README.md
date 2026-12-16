# qubesd keeps a named disposable's old default disposable template in its system-info cache, and a 4,500-digit update count raises an unhandled error

Two small qubesd bugs on Qubes OS 4.4 (development):

- Changing a halted named disposable's template also changes its default disposable template. The qrexec policy call `internal.GetSystemInfo` kept the old value until the qube started.
- A `qubes.NotifyUpdates` call with a count of 4,500 digits makes qubesd log an unhandled `ValueError`. The call fails, and qubesd keeps running.

The first run also claimed that the count check lets non-ASCII digits through. The second run refuted that. A UTF-8 U+0662 (Arabic-Indic digit two) got "Update count is not a digit".

The tests showed no security impact. Only dom0, or a management qube allowed to change properties, changes the template. In the run, the cache caught up when the qube started, and a halted qube makes no calls. The default policy lets any qube call `qubes.NotifyUpdates` in dom0. The long count only fails that call and adds a traceback to dom0's journal.

## Result

| Check | First run | Second run |
|---|---|---|
| Halted named disposable's template changed: `default_dispvm` in the cache | old value, while the property had the new one | old value until the qube started, then the new one |
| `qubes.NotifyUpdates` with 4,500 ASCII digits | unhandled `ValueError` | unhandled `ValueError` |
| `qubes.NotifyUpdates` with a non-ASCII digit | claimed from the source, not sent | refused: "Update count is not a digit" |

## The decisive lines

From [the second run](logs/verification/f05.log), lines 11-32:

```text
BEFORE template change -> GetSystemInfo default_dispvm: ver-dvm1 power: Halted
[...]
$ qvm-prefs ver-named-disp template ver-dvm2  [rc=0]
AFTER template change (halted) -> GetSystemInfo default_dispvm: ver-dvm1
$ qvm-prefs ver-named-disp default_dispvm  [rc=0]
  OUT: ver-dvm2
$ qvm-start ver-named-disp  [rc=0]
AFTER domain-start -> GetSystemInfo default_dispvm: ver-dvm2
[...]
  OUT: Dec 14 20:14:05 dom0 qubesd[18615]: ERROR app[18615]: failed call b'qubes.NotifyUpdates'+b'' (b'ver-named-disp' → b'dom0') with payload of 4500 bytes due to 'unhandled exception'
  OUT: Dec 14 20:14:05 dom0 qubesd[18615]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
[...]
  OUT: Dec 14 20:14:07 dom0 qubesd[18615]: qubes.exc.ProtocolError: Update count is not a digit
```

The log shows only the `internal.GetSystemInfo` results, not the call. See the `BEFORE` and `AFTER` lines.

## Cause

This is a reading of the source on `main` [fb2b66d8][main]. The system-info cache refreshes on `domain-start` and `property-set:default_dispvm`, but not on a disposable's template change ([internal.py, lines 41-66][events]). A disposable's `default_dispvm` defaults to its active template ([dispvm.py, lines 319-327][default]), so a template change changes it without one of those events. The update notification checks the count with `isdigit()` and converts it with `int()`, with no length limit ([misc.py, lines 140-146][notify]). The byte payload's `isdigit()` accepts only ASCII digits, so it rejected U+0662. Python refuses to convert more than 4,300 digits by default.

## What ran where

Qubes OS 4.4.1 (development) ran in a KVM virtual machine with `qubes-core-dom0` 4.4.1-1.96, from the 14 December 2026 image. The installed files involved here match qubes-core-admin `main` at e4f81ba1, and they are unchanged on `main` at fb2b66d8. KSM was on in the host and off in dom0, and no result depends on timing or memory. The [lab record][lab] has the versions and hashes.

## How to reproduce

The second run's commands are in lines 8-27 of [its log](logs/verification/f05.log). They create two disposable templates and a named disposable, change its template while it is halted, and send the two counts from the named disposable. To see the cache, compare `qvm-prefs <named disposable> default_dispvm` with the default disposable template that qubesd's system-info call returns for that qube.

## The first run

[d5_admin_matrix.py.log](logs/first-run/d5_admin_matrix.py.log) has the stale cache entry in section 1 (lines 11-21) and the 4,500-digit count in section 3. Its section 1 also shows the cache right after a switch to the Whonix disposable template. That switch changes the qube's tags, and tag events are on the refresh list. [d5b_target_dom0.py.log](logs/first-run/d5b_target_dom0.py.log) has the checks of a qube with Admin API rights over one other qube, and the memory reports from a qube. The [audit notes][audit] list those passing checks.

## Not covered

- Whether a wrong `@dispvm` target can follow from the stale entry.
- Qubes OS 4.3. The same count check and the same cache event list are on `release4.3`, but no 4.3 system was run.
- Real hardware.
- A fix.

## Files

- [logs/verification/f05.log](logs/verification/f05.log): the second run.
- [logs/first-run/](logs/first-run/): the first run, with the Admin API checks.

The logs shorten test qube, feature and file names and omit private host names and paths. No other edits were made. The scripts aren't included. The logs show commands, return codes and output. Steps performed directly by the scripts show only a result or nothing. Lines starting with `$` ran in dom0, and `IN <qube> $` lines ran inside that qube.

[main]: https://github.com/QubesOS/qubes-core-admin/tree/fb2b66d8a11b8d11ded97decce978ce9b18c6f28
[events]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/internal.py#L41-L66
[default]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/dispvm.py#L319-L327
[notify]: https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/misc.py#L140-L146
[lab]: ../QubesOS__qubes-core-admin__r4.4-live-checks-2026-12-14/README.md
[audit]: ../../docs/audits/exp-u36-2026-12-14.md

Nothing on this page was checked by hand.

Models used: the finding by Gemini 4 Carbon, the second run by Gemini 4 Neon and Gemini 4 Carbon, its review by GPT 6.3 Astra, the source check, log clean-up and this page by Claude Opus 5.5, the review of the plan for these pages by GPT 6.3 Astra, and the review of this page by Gemini 4 Neon and GPT 6.3 Astra.

Written with AI assistance.
