I would hold this change. A second refresh can remove the Start shortcut from a standalone qube, and the existing integration tests use an application object the new lookup cannot handle.

This private review covers desktop-linux-common #81 at `496945d1ce` and admin-client #534 at `02e525b17b`. It covers ordinary operation, compatibility and recovery. It is not a security sign-off or a live Qubes test.

## Blocking

1. A second refresh removes “Start qube” before the first application sync.

   `qubesappmenusext/__init__.py:169-177` prepares the store but does not seed Start for a new standalone qube. The first GUIVM update creates it locally (`qubesappmenus/__init__.py:682-693,790-793`). A later fetch replaces that directory with the still-empty dom0 copy (`:126-135`). The existing cache root prevents initialization from running again.

   Run `test_start_survives_a_second_refresh` with an empty store and two fresh `Appmenus` instances. The base keeps Start and Settings on both updates. The PR leaves only Settings on the second. The test uses real archive functions, a substitute RPC transport and mocked desktop registration. Initialize the source in dom0, or regenerate the built-in entry after each refresh when appropriate. See `logs/base-start.log` and `logs/ordinary.log`.

2. Template lookup raises `AttributeError` with the server's VM objects.

   `qubesappmenus/__init__.py:100,147,159` reads `vm.app.local_name`. The unit fixture supplies it (`qubesappmenus/tests.py:75`), but `qubes.app.Qubes` does not. `qubesappmenus/tests_integ.py:166-183` passes server-side templates to these helpers. The integration harness creates its application in `qubes/tests/__init__.py:914` in core-admin.

   I used the real server classes offline and mocked only storage. On the base, `templates_dirs(vm)` returned one directory. On the PR the same call raised `'Qubes' object has no attribute 'local_name'`. Keep server-side lookup on the local path. The failure affects callers using server objects, not the ordinary client CLI. See `logs/core-base.log` and `logs/core-head.log`.

## Non-blocking, in order of impact

3. A transient copy error hides the old menu after migration. `qubesappmenusext/__init__.py:83-93` creates the destination before copying. The next load treats its existence as success. `qubesappmenus/__init__.py:100-104` then prefers that empty directory. In `test_migration_recovers_after_one_copy_error`, the original file survived but a second, fault-free load listed nothing. Switch readers only after copying succeeds. Do not reimport files removed after a successful migration.

4. A failed cache replacement can discard the previous copy. At `qubesappmenus/__init__.py:127-138`, the old directory moves into temporary storage before the new one moves into place. If the second rename fails, cleanup removes the backup. `test_existing_cache_survives_failed_install` injected that one error and found no previous template. Restore the old pair on failure. Both recovery cases are fault-injection results in `logs/ordinary.log`, not observed disk failures.

5. Synchronizing one template now repeatedly scans all domains, even with no remote GUIVM. `qubesappmenus/receive.py:399-403,441-443` visits each child’s `appvms`. In `qubesadmin/vm/__init__.py:435-447` each lookup reads every domain's template. The fixture at `qubesappmenus/tests.py:1283` supplies lists instead. Compare the existing `derived_vms` helper at `qubesadmin/vm/__init__.py:450-483`, keeping the original VM in the update set too.

   | Local children | Template reads by queue | Reads by descendant helper |
   | ---: | ---: | ---: |
   | 4 | 30 | 6 |
   | 16 | 306 | 18 |
   | 32 | 1,122 | 34 |

   `logs/queue.log` counts client calls against `QubesTest`, with caching off. It does not measure elapsed time.

6. RPM upgrades reinstall all 19 obsolete icons. `rpm_spec/desktop-linux-common.spec.in:73-87` uninstalls them, then installs every PNG still in the package directory. The old files were still there during the new `%post`. After the transaction only `qubes.png` remained in the source directory, but all 20 PNGs remained in the 48x48 theme directory. Install only the retained icon. `logs/icons-system.log` shows the transaction with RPM 4.18.2 and xdg-icon-resource 1.1.3. These were icon-only packages using the two trees' PNGs and scriptlets, not complete Fedora packages.

7. The CLI accepts two exports but the receiver reads only the first. `qubesappmenus/__init__.py:971-979,1001-1009` writes separate archives in sequence. `extract_templates` at `:880-900` reads one archive. In `test_two_named_exports_read_by_receiver`, requesting work and home returned only work after extraction. Require a single VM and a single output action for export. The service already requests one VM.

8. The manual promises an icon path even when there is no icon file (`doc/tools/qvm-appmenus.rst:56`). `qubesappmenus/receive.py:236-241` writes `%XDGICON%` in that case. `qubesappmenus/__init__.py:284-290` only translates file-backed icons. `test_documented_icon_field_without_custom_icon` got the literal placeholder. Document the fallback or return an agreed value for it. See `logs/ordinary.log` for both CLI contracts.

## What passed and what remains unverified

The existing suites passed: 40 menu tests on each client revision and 89 companion tests. `logs/ordinary.py` adds six independent checks. The desktop and PNG round trip passed byte for byte. The five failures correspond to findings 1, 3, 4, 7 and 8. Run `python3 -m unittest -v ordinary` from the desktop tree with the logs directory, client and image converter on `PYTHONPATH` and client metadata installed.

The policy at `qubesappmenus/90-default-appmenus.policy:6` routes requests to dom0. The wrapper at `qubesappmenus/qubes.GetAppMenuTemplates:3-15` rejected a missing name with status 2 and passes one quoted argument after `--`. The export branch checks the local role and the caller relationship before writing. Existing tests 163 and 165 distinguish self, displayed qubes, template ancestry and unrelated callers. Test 164 substitutes the authorization decision. These are unit results, not proof of live policy enforcement.

The new service sends a tar archive, not the line-oriented application list or the pipe-separated CLI listing. Tests 160-162 and 164 passed for the supplied refresh, fallback, invalid-member and export cases. The round trip also checked a dotted application name and a real PNG. The old line limits in `qubesappmenus/receive.py:58-59` describe the listing only. I did not verify an archive resource ceiling, search for boundary bypasses, exhaustively test malformed input or run live cross-GUIVM checks.

The client change supplies `get_if_allowed` (`qubesadmin/features.py:142-156`), not an archive parser. Release 4.4.3 contains the companion merge. Test 182 passed with a refused template feature read. Tests 170-172 cover queue routing, running state and removed qubes. Test 153 checks directory mode `02775` and one-time migration with substitute account data, not actual dom0 ownership.

The staged install matched the Debian file list. The service was `0755`, the policy `0644`, and both staged commands displayed help. The remaining PNG and settings SVG were present. `.qubesbuilder` still names both build targets after deletion of `Makefile.builder`. I did not build full distribution packages, run a live desktop, boot a VM or upgrade Qubes.

Written with AI assistance: GPT-6.3 Astra reviewed the sources and ran the checks without human verification.
