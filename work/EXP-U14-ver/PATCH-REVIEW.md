# Patch review: the audit lane's patches, read as the project maintainers would

Reviewer: lane EXP-U14-ver (did not write these patches). Each patch was read against the
shipped tags (`qubes-desktop-linux-manager` v4.3.26 `04cf4265`, `qubes-manager` v4.3.25-1
`15f8d8e1`) and upstream `main` (`364dc8a9`, `55a87fe7`), and where it mattered built as an
RPM and run in a private Qubes OS 4.3.2 lab. Every patch bundles several unrelated changes
under one subject; the corrected series in `patches/` has one commit per problem.

## finding-01: global_config: separate device attachment modes/backends and clear read-only

| Hunk | Verdict | Why |
|---|---|---|
| `assignment_id()` gains devclass, backend, mode, sorted options | keep, simplified | Backend and mode are the two demonstrated merges. devclass cannot collide (port ids are class specific), and sorting the options changes nothing the code relies on. |
| `save()` also drops `read-only` before re-adding it | **unsafe as written** | The dialog only treats the value `True` as set. A rule made with `qvm-device --ro` stores `read-only=yes`, is shown unticked, and with this hunk loses the option on the next save. Live: `logs/lane-patch.log` (`read-only=yes` before, no option after). The corrected commit reads the value the way qubesd does (true, yes, 1, on). |
| `update()` sets `valid` from `device_identity_required or port_required` | drop | Replaces one wrong rule with another: it ignores the wrapper's own `valid` flag (unknown options) and no longer starts from True for new rows. Not needed for the double-click problem. |
| `fill_combo_with_devices()` re-keys an earlier device with the same id | keep (same idea) | Needed: two devices with one device id hide each other. |
| `edit_rule()` returns for rows that are not valid | keep | Two lines; the Edit button already has this rule. |
| `save()` removes deleted rows first | keep | |

## finding-02: settings: fix PCI strict-reset port_id format and option removal

Correct and small. Changes against it in the corrected commit: the applied state is recorded at the
end of `__apply_devices_tab__` (so OK and Apply behave the same) instead of in `apply()`, and
`define_strict_reset_devices()` is not made re-entrant (it is called once). The value test uses the
same set as qubesd 4.3.54 (1, yes, true, on).

## finding-03: qui-devices: fix disposable template lifecycle, internal feature, and Device equality

| Hunk | Verdict | Why |
|---|---|---|
| new `domain_added` handler | **drop** | Not needed. qubesd sends `property-set:template_for_dispvms` for a created or cloned template and the shipped widget lists it (live: `logs/before-4.3.26.log`, scenarios new-dvm, clone-dvm, issue-10754). The commit says "Fixes QubesOS/qubes-issues#10754"; it does not. |
| `domain-pre-delete` -> `domain-delete` | keep | Confirmed live. The rewritten `remove_domain_item` body (discarding by name from five sets) is not needed; the one-word event change is enough. |
| `if not value` -> `if value` in `update_internal_feature` | **incomplete** | The early return on `bool(value) == bool(oldvalue)` stays, and `domain-feature-delete` carries neither argument, so removing the feature is still ignored. Live with the lane build: `logs/lane-patch.log` (internal-unset). The lane's unit test passes because its mocked delete event carries `oldvalue="1"`, which qubesd never sends. |
| `Device.__eq__` by full id | drop | True that two devices with the same description compare equal, but no wrong behaviour follows in the widget today (devices are kept in a dict by id). Not tied to qubes-issues#10181. |
| `api_name: name` in qubes-device-agent | **wrong, would regress** | qubesd sends plain qube names as targets and only uses `@dispvm:` as an icon key for DispVM-class qubes (`qubes/ext/utils.py`, `_do_confirm_device_attachment`). The window checks the returned name against the targets, and so does qubesd. With this hunk a running disposable can no longer be chosen. Installed-module check: `logs/device-agent-check.log`. |

## finding-04: global_config: fix qmemman.conf save corruption and post-save widget resets

Mostly right. The corrected series keeps `has_option`, `.values()`, the two "new initial value"
lines, the `_rule_filter` comparison and the `_ok()` change, each as its own commit. Left out: the
regex rewrite of the key match and the trailing-newline guard (not needed for the demonstrated
problem), and catching `ConfigParserError`/`ValueError` in `MemoryHandler` (with `has_option`
the start no longer fails; a file that does not parse at all would also stop qmemman, so greying
out two fields is not the place to handle it).

Note for the write-up: the patch description and report say the shipped `qmemman.conf` has the two
keys commented out. It does not (`rpm -qf`, file content and `rpm -V` in `logs/before-4.3.26.log`).

## finding-05: settings: escape device/app search terms and guard unset prohibit-start removal

Fine as is; kept as two commits (search, prohibit-start) without the extra try/except.
`re.escape` changes one thing a user could notice: a search such as `sata|smbus` used to match
either word and now matches the literal text. The search boxes were added as plain word filters
(upstream tests use plain words only), so this is the intended reading.
