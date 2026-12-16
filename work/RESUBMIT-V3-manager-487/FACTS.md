# FACTS: QubesOS/qubes-manager#487 (rewritten; body edited in place on the closed PR)

Title stays: `settings: show and clear the PCI no-strict-reset option [bug:low]`. Kind bug, no security claim.
Audience: the package maintainer (marmarta), who closed the PR for an unreadable description and an
incomprehensible code comment. Short, plain, no headings, no bold-label lists. Tree that ships: 3152a54e (two
commits on upstream `main` 55a87fe7ae5d: the fix, then the tests). The fix commit changes 2 files, +57/-30.

## Visible (V)

- Symptom: in Qube Settings, Devices, the dialog behind "Configure strict reset for PCI devices" never shows a
  device as selected, even when its assignment has `no-strict-reset` set, and unselecting a device there and
  pressing Apply changes nothing. So the window can turn the option on but not off. Reported by marmarek in
  QubesOS/qubes-issues#5554; still the same with qubes-manager 4.3.25-1 on Qubes OS 4.3.2 and on `main`.
- Cause: the window stores the port ids of those devices as `00:1f.3` and compares them with the `00_1f.3` form the
  device list uses, so nothing ever matches.
- Change: keep the choice per device instead of per port. The window marks the rows of the devices tab whose
  assignment has the option, the dialog and Apply compare the devices of the rows (as Apply already does when it
  removes assignments), Apply writes the choice to each assignment of the device whose stored option differs,
  removes the option instead of storing `False` (qubesd before qubes-core-admin 4.3.54 reads a stored `False` as
  on), and reads the choice back after Apply, so a second change in the same window works. A stored value is read
  the way qubesd reads it, so a `False` written by another tool shows as off.
- Why per device (one clause): a device added in place of a missing one doesn't inherit the missing device's
  choice, missing devices at one port keep their own choice, and a device-only assignment that matches two
  devices marks both.
- One rule says which assignments carry a device's choice: a present device has every assignment that matches
  it; the row of a missing device has its own assignment only, because a port-wide assignment of its port
  belongs to the device now at that port (so choosing the option for a missing device never turns it on for the
  present one).
- What the change doesn't touch: how assignments are created and removed on Apply (unchanged from `main`).
- Trailer: `Fixes QubesOS/qubes-issues#5554`, then the one-sentence disclosure naming the models.

## Testing and verification spoiler (T)

- Live on bare-metal Qubes OS 4.3.2 (KSM off, real display): the official qubes-manager 4.3.25-1 package, then the
  tag plus these two commits built from the repository's spec file, then the official package again. Eight
  scenarios per run. Official: the dialog shows the device unselected while the option is set, and unselecting it
  and Apply leave the option on. With the commits: the device is shown selected, unselecting and Apply remove the
  option, selecting and Apply set it again, and a second Apply in the same window works. With a port-wide
  assignment without the option and a device-specific one with it for the same device, the row shows selected and
  unselecting it removes the option from the device-specific assignment and leaves the port-wide one as it was. A
  device added in place of a missing one gets no option; with a port-wide assignment of a present device and the
  assignment of a missing device at the same port, choosing the option for the missing device writes its own
  assignment and leaves the present device's alone (the official package writes the present device's assignment
  and then shows both selected); a device-only assignment that matches two identical network controllers shows
  both rows selected (the official package shows neither). Adding a device with "no
  strict reset" chosen, removing it, and saving the Advanced tab work the same with both packages. Official again:
  the same as the first run; stock package restored, `rpm -V` clean.
- Unit: the repository's CI jobs in a container: pylint 10.00/10; 427 passed, 1 skipped (`main`: 422). Five new
  tests; all five fail on `main`; four fail with the closed head's per-port code.
- Not tested: starting a qube with the device attached (the assignment was read back from qubesd), and pointer input
  (a script pressed the buttons). Not changed and not covered: Apply with a device-only assignment that matches
  several devices (the existing removal pass can't map it to one device), and a missing device at a port with no
  device (the client gives its row a placeholder id, so Apply doesn't find its assignment); both behave as on
  `main`.
- Known limit (one clause, in the fold): with qubesd before qubes-core-admin 4.3.54 a stored `False` shows as off
  here while that qubesd applies the option; selecting the device and Apply writes `True`, which every version
  reads as on.
- Screenshots, one pair: the dialog for a device whose assignment has the option, official package (not selected)
  and with the commits (selected). Embedded from the proof folder at a commit permalink (the publisher fills the
  URL): `shots/stock1-strict-off-strict-reset-dialog-1.png`, `shots/v3-strict-off-strict-reset-dialog-1.png`.
- Proof link: PROOF_URL (the publisher replaces it with the permalink of
  `proofs/QubesOS__qubes-manager__487-v3/README.md`).
- The revised commits: the PR is closed, so its branch can't be updated without losing the Reopen button; the two
  commits are in the proof folder as `final.patch` and get pushed to this branch once it is reopened.

## Lower-priority trace folds (F)

One fold each, decisive lines only (the command and the few output lines), full logs on the proof page:
- "Official package": the strict-off lines (dialog shows False; option still True after Apply).
- "With the commits": the strict-off lines (dialog True; option gone after Apply), the strict-on second Apply, the
  two-assignments lines, the replacement lines, the lost-at-port lines, the device-only lines.
- "Official package again": the strict-off lines.
- "Unit tests": the pylint score and the pytest totals on the branch and on `main`.
In the folds the qube is "test-hvm" (named `e2e-v3487-hvm` in the raw logs on the proof page).

## Not in the body (X)

Host name, boot ids, lane names, the council rounds, the closed head's behaviour, the earlier runs and trees, the
screensaver, KSM (not a timing claim), the libvirt refusal of a non-existent port.

## Models (for the disclosure sentence; from the proof page table)

Code and tests: Claude Fable 5.1. Text: Claude Fable 5.1 (prose_writer). Reviews of code and text: GPT 6.3 Astra.
The finding came from a Gemini 4 Carbon audit lane (the problem was reported by marmarek).
