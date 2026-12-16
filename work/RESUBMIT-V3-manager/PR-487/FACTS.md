# FACTS: QubesOS/qubes-manager#487 (held; no body written)

Title: settings: show and clear the PCI no-strict-reset option [bug:low]. Kind bug, no security claim.
Symptom: Qube Settings never shows which PCI devices have no-strict-reset set, and unselecting a device there doesn't turn
the option off (QubesOS/qubes-issues#5554, reported by marmarek).
Cause: define_strict_reset_devices() converts port ids from 00_1f.3 to 00:1f.3, so they never match the dialog's and
Apply's port ids.
Change: keep the port id as it is; remove the option instead of storing "False" (qubesd before 4.3.54 reads any stored value
as on, QubesOS/qubes-issues#11357); read a stored value as qubesd 4.3.54 and later does; remember what Apply set.
Verification: published live record 8f6adc3b (official 4.3.25-1, with the commit, official again: shown selected, cleared,
second Apply; normal use: adding a device with the option, removing it, another setting). CI on the split commits: 422 and
424 passed, 1 skipped; pylint 10.00/10; both new tests fail with the fix commit reverted.
Limits: a device that replaces another at the same port inherits its choice (live, w2 2a-pr-head.log); with qubesd 4.3.53
or older a stored "False" shows unselected while qubesd applies the option.
References: Fixes QubesOS/qubes-issues#5554.
