# Responses, RESUBMIT-V3-manager-487 round 1 (plan)

Author: Claude Fable 5.1 (writer gate; the session ran on the `ai-gateway-anthropic` route of the same model after a
provider fallback). Critic: GPT 6.3 Astra, 4 blocking points, verdict "blocks submission", choice A revised.

Evidence: tree 8ac2478fdb6f771197ed9aaca2e34fc6a556901e (commits 4b924a9 fix, f0644a1 tests on upstream `main`
55a87fe), `arms.log` (six arms in the CI image), `ci-final.log`, `ci-main.log`.

## Blocking

1. A lost device at an empty port loses its id: `devices.py:330-352` returns an `UnknownDevice` with the placeholder
   id `0000:0000::?******` when the port has no device, so `matches()` alone misses that row.
   Reproduced (arm `arm-matches-only`: `test_610` fails with the reader reduced to `matches()`). Fixed in the owner:
   `define_strict_reset_devices()` marks the rows the assignment matches, or, when none does, the row the devices
   tab built for it (`assignment.device`, which never raises on that path: no row matched, so at most one device
   does). Not taken: building lost rows with `UnknownDevice.from_device()`. That changes the identity Apply's
   removal loop compares (`ass.device not in new_devs`), so every Apply would unassign a lost device at an empty
   port; it is a change to the tab's rows beyond this bug. Two assignments at one empty port still share the
   placeholder id, as on `main`; that is a client limitation and its own tracker item.
2. A shared (device-only, multi-match) assignment edited through one of its rows, and Apply's `ass.device` raising
   `ProtocolError`. Out of scope, on `main` as well: `__apply_devices_tab__()` on `main` calls `ass.device` for
   every assignment in its removal loop, so Apply on any tab already raises `ProtocolError` (an `AssertionError`,
   not caught) for such an assignment. This change adds nothing to that path and only makes the window open and
   show every matching row selected (`test_608`; live `device-only` scenario opens the dialog and presses Cancel).
   Recorded as its own tracker item (Apply with a device-only assignment that matches several devices).
3. The replacement claim exceeds what the manager stores: Qube Settings creates port assignments (`device_id='*'`),
   which match a replacement at that port by design. Accepted, wording changed in the plan, the commit message and
   the facts: "a device added in place of a missing one doesn't inherit the missing device's choice" (the missing
   device's assignment carries a specific id, which the new device doesn't match). An existing port-wide
   assignment keeps its scope; `test_601` is unchanged.
4. The requested comment stays on the closed branch; where can the reviewer read the revised diff? Accepted: the
   reopen request links the proof page, which carries `final.patch` and the two commits as a readable diff, and
   says plainly that the branch gets the two commits once the PR is reopened (GitHub disables Reopen after a push
   to a closed PR's branch). The body describes the revised code and says the same in its Testing and verification
   fold. The one code comment marmarta called incomprehensible (`# the values qubesd takes as "on"`) is replaced
   by two sentences that say what is stored and which values qubesd reads as on; the other two comments say why
   the option is removed rather than stored as `False`, and why the applied choice is kept.

## Non-blocking

- Initialise from the `attached` list fetched by the tab: not done. `define_strict_reset_devices()` is a separate
  method on `main` and keeps its own `get_assigned_devices()` call (cached by qubesadmin after the tab's read);
  merging it into `__init_devices_tab__()` would move code that this bug doesn't touch.
- Dialog identity by position or by item data: position, the smaller diff (removes the text-keyed dict, adds no
  attribute); the dialog is modal and unsorted.
- `qbool`: not used, as noted in the plan (not in the 4.3 client, raises on values qubesd reads as off).
- Apply: `True` or `pop` only the one option; both snapshots updated after a successful Apply (inside the `try`);
  removal, Apply and re-add in one window covered by the snapshot filter (`dev in new_devs`); Cancel leaves qubesd
  untouched (the dialog only edits the pending list).
- Tests: `settings_fixture` beside `test_604`, two commits. Arms recorded: `test_605`, `608`, `609`, `610` fail on
  `main` with the tests and with the fix reverted; `606` fails on the truthiness mutant; `607`, `608`, `609` fail
  with the PR head's per-port code; all six pass on the fix tree. The second subject stays `tests: cover the PCI
  no-strict-reset option in Qube Settings` (60 characters, style-check clean).
- Verification: CI jobs run on `main` and on the tree (`ci-main.log`: 422 passed; `ci-final.log`: 428 passed,
  1 skipped, pylint 10.00/10, screenshots job passed, coverage report included); live run on bare-metal Qubes OS
  4.3.2 with the packaged official, test and official-again arms, whole-screen shots; tree hash recorded.
- D0 points on the plan's prose: the plan is internal; the PR body is written by the prose step from FACTS.md.
- Reopen request: asked directly, with the diff link, no review history.
