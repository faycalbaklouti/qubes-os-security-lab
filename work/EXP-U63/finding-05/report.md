# EXP-U63 finding 05: the system info cache keeps a named disposable's old default disposable template, and `qubes.NotifyUpdates` fails on more than 4,300 digits (independent live re-run of EXP-U36-05)

Verdict: **confirmed** for both parts on current `main`. Tier: live, nested Qubes OS R4.4 development lab (KSM on at L0). Kind: reliability bugs (`bug:low` as in EXP-U36). Tracker note only.

## Part 1: stale `default_dispvm` in the system info cache (script `50-f05.py`)

| Step | `qvm-prefs ndisp default_dispvm` | `get_system_info()` (what the policy daemon uses) | Policy for `qubes.OpenURL` `ndisp` -> `@dispvm` |
|---|---|---|---|
| named disposable `ndisp` created on `dvm-a` | `dvm-a` | `dvm-a` | allow, target `@dispvm:dvm-a` |
| `qvm-prefs ndisp template dvm-c` (halted) | `dvm-c` | **`dvm-a`** | allow, target **`@dispvm:dvm-a`** |
| after an unrelated `qvm-tags vault add/del` | `dvm-c` | `dvm-c` | allow, target `@dispvm:dvm-c` |

Code (fb2b66d8): `SystemInfoCache.vm_events` (`qubes/api/internal.py:41-66`) has `property-set:default_dispvm` but not `property-set:template`; a `DispVM`'s `default_dispvm` defaults to its active template (`dispvm.py:319-327`), so changing the template changes it without an event the cache watches.

## Part 2: `qubes.NotifyUpdates` digit limit

| Payload from `work` | Guest rc | qubesd |
|---|---|---|
| `1` | 0 | handled |
| 4,300 digits | 0 | handled |
| 4,301 digits | 1 | "failed call b'qubes.NotifyUpdates' ... due to 'unhandled exception'", `ValueError: Exceeds the limit (4300 digits) for integer string conversion` |
| 4,500 digits | 1 | same |

qubesd stayed active. `bytes.isdigit()` accepts only ASCII digits, so the Unicode-digit claim of EXP-U36 stays refuted (EXP-U36-ver). EXP-U62 saw the 4,500-digit failure on R4.3.2 bare metal too, so part 2 is not R4.4-only.

## Differences from EXP-U36 and EXP-U36-ver

Matches both parts; adds the exact digit boundary (4,300 handled, 4,301 fails) and the policy decision that follows the stale cache.
