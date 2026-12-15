# Judgement: qubes-manager PR for qubes-issues#5554 (posted as QubesOS/qubes-manager#487)

A maintainer needs to see first that the strict-reset dialog shows the option as off while it is on and can't clear it, and that this still happens on Qubes OS 4.3.2 although #5554 was closed at R4.0 end of life. The lane's text said both in its first paragraph, so the lead stayed.

The decisive evidence is the before/after table and the two full-screen dialog captures. I looked at both: with the official package the device row is not highlighted, with the commit it is. Both stay visible.

Changes made: the table went from three columns to two, and the third run (official package again) went from a 5.5 KB fold to one log link in the "Tested" paragraph, because it repeated the first run. Long sentences were split. The commit subject went from 66 to 55 characters ("settings: show and clear the PCI no-strict-reset option"); the tree is unchanged (262ec9fa). Three folds remain: official run, run with the commit, unit tests.

Maintainer view: the fix is the obvious small one in the existing code. It drops the stray replace("_", ":") in define_strict_reset_devices(), removes the option instead of storing False, and records the applied list. The accepted "on" values match core-admin's pci.xml (2ae2cf76 on main, 11420daf in v4.3.54). The tests follow test_vm_settings.py's style. Open PR #458 (ben-grande) touches settings.py but none of these lines; the lane's merge check found no new conflict with any open PR.

Priority [bug:low]: GUI-only, a niche option, qvm-pci shows and changes it correctly, and no attacker is involved (the dom0 user sets the option). The misreported option does weaken device isolation, which argues for mid, but it only arises after the user enabled it, and #5554's P: default is the template default, not a triage decision.
