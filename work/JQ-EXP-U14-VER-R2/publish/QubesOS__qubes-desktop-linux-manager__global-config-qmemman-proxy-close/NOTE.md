# Global Config: a commented-out memory key stops it from starting, and two smaller problems

Three small problems in Global Config, found by reading the code and confirmed on a live system. Global Config doesn't start at all when `vm-min-mem` or `dom0-mem-boost` is commented out in `/etc/qubes/qmemman.conf`, although qmemman itself accepts that and uses its default. On a system without Whonix qubes, the Updates page reports "Update proxy settings" as unsaved after an update proxy exception was saved. "Apply Changes and Close" closes the window even when the save failed.

No user has reported these three, so they stay in this tracker, as marmarek asked on qubes-devel for problems that only code analysis found. None has a security impact.

The same finding also found that saved values jump back after "Apply Changes" (the dom0 update qube, the update-check exceptions, the memory fields). That part was reported by a user as qubes-issues#8753 and has its own record: [values after Apply](../QubesOS__qubes-desktop-linux-manager__global-config-values-after-apply-8753/README.md).

## How to see it

On Qubes OS 4.3.2 with `qubes-desktop-linux-manager-4.3.26-1`:

1. In dom0, comment out the `vm-min-mem` line of `/etc/qubes/qmemman.conf` and start `qubes-global-config`. It exits with `configparser.NoOptionError: No option 'vm-min-mem' in section: 'global'`. Put the line back afterwards.
2. On a system without Whonix qubes, open Global Config, Updates, add an exception under the update proxy settings and press Apply. The page still reports "Update proxy settings" as unsaved, also after it is reopened.
3. Make `/etc/qubes/qmemman.conf` unwritable for the user, change a memory field and press "Apply Changes and Close". The error is shown and the window closes, so the change is lost.

## Still in current code

`QubesOS/qubes-desktop-linux-manager` `main` at `364dc8a94d3d` (14 Dec 2026), the same in the shipped 4.3.26:

| Problem | Where |
|---|---|
| A memory key missing from `[global]` raises `NoOptionError` when the page loads | `qubes_config/global_config/basics_handler.py:361-365` (`QMemManHelper.get_values()`) |
| When a key has to be added on save, only its name is written, not `key = value` (the stock tool can't reach this, because it doesn't start in that case) | `basics_handler.py:416` (`for line in lines_to_add:` iterates over the dict keys) |
| The update proxy page compares the exceptions with the policy rules minus the last two; without Whonix there is only one default rule | `qubes_config/global_config/updates_handler.py:602` (`self.rules[:-2]`) |
| "Apply Changes and Close" quits whether or not the save worked | `qubes_config/global_config/global_config.py:702-704` (`_ok()`) |

## Fix

Three commits on `main`, one per problem, in the proof folder's `patches/`: use qmemman's default for a missing key and write the full `key = value` line; compare the update proxy exceptions with the policy rules minus the default rules (the way the exception list itself is built); close the window only when the save worked.

## Test results

Three runs in a nested Qubes OS 4.3.2 lab, in this order: the official `qubes-desktop-linux-manager-4.3.26-1`, a build of the same version with the commits, and the official package again (KSM was on at the outer host; nothing here depends on it). Global Config ran in the real XFCE session against the real qubesd, `qmemman.conf` and policy files; a script drove its buttons through GTK, and for the first case the real `qubes-global-config` command was started.

| Case | Official 4.3.26-1 | With the commits | Official again |
|---|---|---|---|
| `vm-min-mem` commented out | doesn't start: `NoOptionError` | starts with the default, writes a correct `vm-min-mem` line on Apply | as in the first run |
| no Whonix; add an update proxy exception, Apply | "Update proxy settings" unsaved | nothing unsaved | as in the first run |
| "Apply Changes and Close" with a failing save | error shown, window closes | window stays open | as in the first run |

Changing the memory fields with the shipped file writes correct lines in all runs. qmemman starts with `vm-min-mem` commented out. Unit tests: 355 passed on `main`, 356 with the whole series; the regression tests written for these cases fail on `main` and pass with the commits.

Not confirmed: an earlier write-up said that saving the memory settings corrupts the shipped `qmemman.conf`. It doesn't; the shipped file sets both keys, and the faulty loop only runs when a key is missing, in which case the stock tool doesn't start.

Full record with logs, scripts and patches: [README.md](README.md)
