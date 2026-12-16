# PR 487: keep the code, rewrite its comment, split the commit, rewrite the text (closed PR)

QubesOS/qubes-manager#487 "settings: show and clear the PCI no-strict-reset option [bug:low]". Closed without merge by
marmarta at 2026-12-15T16:11:43Z (MAINTAINER-THREAD.md). PR head 54f38f00 (tree 262ec9fa). Decided by Claude Opus 5.5,
16 Dec 2026. Queue as pr-keep; never push to the closed branch.

## Owner note (C1.2)

1. Owner: VMSettingsWindow keeps which assigned PCI devices have no-strict-reset: define_strict_reset_devices() fills
   current_strict_reset_list (what qubesd has) and new_strict_reset_list (what the user wants); the strict reset dialog
   edits the second; __apply_devices_tab__() writes the difference.
2. Existing code: the new-assignment branch already writes the option only as True; the fix makes the change branch do
   the same (pop on off).
3. Siblings: the dialog and Apply compare qubesd's port ids (00_1f.3); only define_strict_reset_devices() converted them.
4. Places changed: define_strict_reset_devices() and __apply_devices_tab__(); two tests next to the device tests.

Duplication (C3.7): the "option on" test: 1 place on base, 1 on head. Port id form: 2 forms on base, 1 on head.

## Code: kept, comment rewritten

Written by Claude Opus 5.5 (lane EXP-U14-VER-R2; transcript on aws2: 177 assistant messages, all claude-opus-5-5).
marmarta called "the comment inside" incomprehensible; the one code comment is rewritten, and two test comments and the
helper docstring are clarified. settings.py and test_vm_settings.py compile to the same code objects as the PR head
(samecode.py, Python 3.13.9 in the CI image), so the published live proof (8f6adc3b) applies.

Not taken: the per-device revision of lane RESUBMIT-CODE-manager-w2 (15 Dec). Its council round 4 reproduced two new
failures (Qube Settings no longer opens for a device-only assignment that matches several devices; two missing devices
with the same label swap choices), and fixing them grows the code. Its transcript isn't on aws2 either.

Limits written into the facts: the choice belongs to the port, so a device that replaces another at the same port shows
the old choice (live: w2 2a-pr-head.log); with qubesd 4.3.53 or older, an existing stored "False" shows unselected while
qubesd applies the option (QubesOS/qubes-issues#11357, fixed in 4.3.54).

## Commits (C4.7)

474909b "settings: show and clear the PCI no-strict-reset option" (message rewritten plainly), e9e7703 "tests: cover the
PCI no-strict-reset option in Qube Settings". CI: see logs/ci-487-*.log.
