# Qube Settings: error dialog when searching for "[" or "(", and a save error after "Prohibit start" with an empty rationale

Typing an opening bracket or parenthesis into the device search box of Qube Settings raises the "Houston, we have a problem" dialog. PCI device names often contain both, as in `[AHCI mode]` or `(ICH9 Family)`. The application search box uses the same code. In the Advanced tab, ticking "Prohibit start" with an emptied rationale makes the save fail, and the changes that come after it in the same window are not saved.

No user has reported either problem, so they stay in this tracker and were not sent upstream. Neither has a security impact. The tracker note for both is [`NOTE.md`](NOTE.md). As of 18 December 2026 the code in question is the same on `main` at a12e503.

## Before and after

"Official" is `qubes-manager-4.3.25-1.fc41`. "With the commits" is a test build of the same version that contains the two commits in [`patches/`](patches/). The official package gave the same results before and after the test builds (`logs/3-official-again.log`).

| Case | Official 4.3.25-1 | With the commits |
|---|---|---|
| 1. Type `[` in the device search box. | error dialog, the list is not filtered | no dialog; the device with `[AHCI mode]` in its name is shown |
| 2. Type `82801I (ICH9`. | error dialog | no dialog; the two matching devices are shown |
| 3. "Prohibit start" with an emptied rationale, then "Allow fullscreen", OK | warning, the fullscreen setting is not saved | no warning, the fullscreen setting is saved, "Prohibit start" stays unset |

The error dialogs say `PatternError: unterminated character set at position 0` in case 1 and `PatternError: missing ), unterminated subpattern` in case 2. In case 3, the official package warns "Feature not set for domain ...: prohibit-start", with the name of the test qube, and `gui-allow-fullscreen` is not saved. With the commits, `gui-allow-fullscreen` is saved and `prohibit-start` stays unset. Case 3 ticks "Prohibit start", empties the rationale (the box unticks itself), ticks it again, sets "Allow fullscreen" to allow and presses OK.

Official package (`logs/1-official.log`):

```text
  [message box shown] Houston, we have a problem... | Whoops. A critical error has occurred. This is most likely a bug in Qubes Manager. PatternError: unterminated character set at position 0 at line 1719 of file /usr/lib/python3.13/site-packages/qubesmanager/settings.py.
  search '[': message boxes raised=1, visible available devices=6
  [warning box shown] Error while changing settings for e2e-u14-hvm! | ERROR: Error while saving changes: Feature not set for domain e2e-u14-hvm: prohibit-start
  after OK (fresh read from qubesd): {'prohibit-start': None, 'gui-allow-fullscreen': None}
```

With the commits (`logs/2-with-the-commits.log`):

```text
  search '[': message boxes raised=0, visible available devices=1
  search '82801I (ICH9': message boxes raised=0, visible available devices=2
  after OK (fresh read from qubesd): {'prohibit-start': None, 'gui-allow-fullscreen': '1'}
```

Official package, after `[` was typed:

![Official: the error dialog raised by the search box](shots/1-official-search-error.png)

With the commits, same input:

![With the commits: the list is filtered and no dialog appears](shots/2-commits-search.png)

## The commits

Both are made on upstream `main` (55a87fe7) and apply unchanged to `v4.3.25-1`.

1. `0001` escapes the typed words before they are passed to `re.search()`, in the device and the application search. One thing changes for users: a search such as `sata|smbus` used to match either word and now looks for that literal text. The search boxes were added as plain word filters, and the upstream tests only use plain words.
2. `0002` removes the `prohibit-start` feature only when it is set.

## Checks

Plain searches give the same lists before and after (`smbus`: 1 device, `intel`: 3). Ticking "Prohibit start" and pressing OK stores the default rationale before and after.

The upstream settings tests pass with and without the commits. 291 passed on `main`, and 293 passed with the series of three commits, which adds two tests for another record. 280 passed on `v4.3.25-1` (`logs/unit-tests.log`). The two regression tests written for these cases during the audit (`scripts/test_search_and_prohibit_start.py`) fail on `main` and pass with the commits. They also cover the application search box.

## How it was tested

Qubes OS 4.3.2 ran as a QEMU/KVM virtual machine. KSM was on at the outer host, and nothing here depends on timing or memory accounting. The lab had Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53-1.fc41` and `python3-qubesadmin-4.3.36-1.fc41`.

The official package is the signed `qubes-manager-4.3.25-1.fc41`. On 13 Dec 2026 it is the newest build in the 4.3 `current` and `current-testing` repositories, and `security-testing` has none.

The test build is `qubes-manager-4.3.25-1.0.u14all.fc41`, from tag `v4.3.25-1` (15f8d8e1) plus three commits. It was built from the package's own spec file in a Fedora 41 container and installed with `rpm -U` (`logs/packages.log`). The three are the two in `patches/` here and the one of the other record for this package, [PCI strict reset](../QubesOS__qubes-manager__settings-pci-strict-reset-5554/README.md). The official packages were put back afterwards, and `rpm -V` reports no differences.

Qube Settings ran in a real XFCE session on dom0's display against the real qubesd. A script (`scripts/t02.py`) opened the tool's own settings window in that session and pressed its buttons through Qt, so there was no pointer input. Message boxes were written to the log and closed by the script. The screenshots are full-screen captures of the lab display, taken from the host.

For the search cases the script set the text of the search field, which fires the same signal as typing. For the rationale it sent a real Backspace key event to the field, because only edits by the user untick the box.

## Not covered

The application search box in the live run: the test qube has no application list. Pointer input. `main` was not run live. Its source keeps the settings window open after a save error, so the user can retry there, but the save fails the same way, and the regression test for it fails on `main`.

## Files

- [`logs/1-official.log`](logs/1-official.log), [`logs/2-with-the-commits.log`](logs/2-with-the-commits.log), [`logs/3-official-again.log`](logs/3-official-again.log): the search and "Prohibit start" cases
- [`logs/packages.log`](logs/packages.log), [`logs/unit-tests.log`](logs/unit-tests.log)
- [`patches/`](patches/): the two commits
- [`scripts/`](scripts/): the driver and its wrapper
- [`shots/`](shots/): the two screenshots above
- [`NOTE.md`](NOTE.md): the tracker note

Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.
