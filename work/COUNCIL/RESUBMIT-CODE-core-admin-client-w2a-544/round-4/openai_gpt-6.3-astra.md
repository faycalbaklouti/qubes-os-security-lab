BLOCKING: none

NON-BLOCKING:
- `qubesadmin/tools/qvm_start_daemon.py:887-888` | The smallest fix is to return before reading GUI properties when the GUI service is disabled or the qube uses another GUI provider. The production diff does only that.
- `qubesadmin/tools/qvm_start_daemon.py:549,879-899` | `DAEMONLauncher` holds the enabled services. `on_domain_spawn()` owns the spawn decision. The only changed filter is at 887-888; scheduling remains at 899. No duplicate decision was added.
- `qubesadmin/tests/tools/qvm_start_daemon.py:43-47,79-129,670-685` | I searched for `enabled_services`, `on_domain_spawn`, `start_gui_for_stubdomain`, GUI helpers and `setup_common_args`. No existing helper combines the two checks. Keep the existing launcher fixture and inline expected calls. `setup_common_args()` requires unrelated requests. The [existing preload test](https://github.com/QubesOS/qubes-core-admin-client/blob/e0746d6fe3540e4f0e8d62556d931290aa7f1511/qubesadmin/tests/tools/qvm_start_daemon.py#L670-L692) uses the same mocking pattern.
- `qubesadmin/tests/tools/qvm_start_daemon.py:768-814` | Keep both tests. Neither merely exercises a guard. `test_043` catches the unexpected GUI request on main and after reverting the fix. `test_044` checks that a local GUI provider still receives the HVM stubdomain launch request. Both pass on the reviewed tree.
- `qubesadmin/tools/qvm_start_daemon.py:882-899` | Keep both operator changes. With `guivm` enabled, the original provider comparison still decides whether to return. No defaults, audio handling, preload filtering, public interfaces or existing tests change.
- Commit message, lines 6-9 | Drop “only” and “every”. Unwatched and preloaded qubes already return at lines 882-883.

CHOICE: n/a

VERDICT: ship
