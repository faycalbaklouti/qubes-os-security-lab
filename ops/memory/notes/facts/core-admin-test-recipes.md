---
description: Read when testing Qubes changes outside CI, especially when signing keys, Salt or other test doubles, installed packages, driver builds or VM fixtures may behave differently from a source checkout.
provenance: "agent suggestion, not a user decision"
---
- qubes-core-admin CI (`checks:tests`) installs OpenZFS and runs `qubes/tests/storage_zfs.py` including `TC_10_ZFSPool` on a real pool (GitLab job 18897607741 on main, 2026-12-11). A ZFS-driver PR whose TC_10 tests were never run can turn CI red; IF7's #9855 fix was held on 2026-12-13 because its new test_031 failed in setup.
- TC_10 does not need 32 GiB free: `setup_test_zfs_pool()` writes a sparse file and its free-space check (`f_blocks * f_bfree`) passes on small disks.
- Recipe on aws3/aws4 (Ubuntu 24.04, zfs kmod 2.4.1; `sudo apt-get install zfsutils-linux`): in a core-admin clone with a sibling `qubes-core-qrexec` clone, run `python3 setup.py -q egg_info --egg-base test-packages`, then `PYTHONPATH=test-packages:../qubes-core-qrexec QUBES_TEST=1 python3 -m pytest -v qubes/tests/storage_zfs.py -k TC_10_ZFSPool` (about 13 s).
- qubes-core-admin-client unit tests need the package installed, because `QubesArgumentParser` reads package metadata: use a `--system-site-packages` venv with `pip install --no-deps -e .`.
- Check the `pyproject.toml` dev dependencies separately. In #550 (`5492f5c309`), `run-tests` discovers every `*.py` under `qubesadmin/tests`. `integ.py:57–58` imports `pytest` and `pytest_asyncio` unconditionally. Missing `pytest_asyncio` stopped discovery on aws2 on 2026-12-27. For the separate wrapper failures, see [[notes/facts/2026-12.md]].

## USB device listing fixtures

On Qubes OS 4.3.2 (`qubes-usb-proxy-dom0` 4.3.6-1), a single USB interface code in QubesDB is six hexadecimal digits, without the `u` prefix. In the 2026-12-28 test, the `qubesd` journal traced the fixture error to `u030101`. The listing check ran successfully with `030101`.

## Installer package sources

Check the target release’s builder configuration before choosing a Lorax test baseline. In QubesOS/qubes-issues#10255 on 2026-06-22, marmarek clarified that R4.2 used the `QubesOS/qubes-lorax` fork, while R4.3 and later used Fedora’s package directly.

For `qubes-anaconda`, check `anaconda.spec.in` on the base and in open PRs. Use a free number for both the patch filename and spec tag. Parse the spec alone and with pending additions. On 2026-12-28 two patches each worked alone but both claimed `Patch0048:`. `rpmspec -P` rejected the combined spec.

For `qubes-anaconda` boot option tests (2026-12-30 review), pair repeated `CMDLINE_APPEND` options such as `ip` or `ifname` with a quoted value outside that list, such as `acpi_osi="!Windows 2020"`. Check that the repeated options survive individually and the quoted value stays together. This tests argument handling, not how `grub2.py` quotes `GRUB_CMDLINE_LINUX` on output.

## Heads boot script regression tests

On 2026-12-30 a reviewer blocked a proposed `linuxboot/heads` patch series despite all eight harnesses passing. These suggested checks address gaps in those tests, not confirmed defects in a release.

- For `mount-boot.sh`, check that the exact command text has a valid signature from the configured boot keyring. Successful plaintext extraction alone does not establish that. Include unsigned input and a signer trusted only by the default keyring as rejection cases.
- For `strip_grub_variables()`, compare the same boot entry in an empty directory and a populated one. A literal wildcard must stay literal, and spaces within the title must survive. An empty working directory alone can hide shell expansion.

## Signing key rotation in CI

In the 2026-12-31 `securedrop-workstation-keyring` review, a proposed expiry check rejected a shipped certificate because it listed expired or revoked historical subkeys alongside a valid signing subkey. Test both the CI workflow and the expiry script with that combination. Check the primary key’s validity separately and require at least one usable signer per certificate within the check’s expiry policy. Include negative cases with an invalid primary or no usable signer. This tests current signing availability, not whether a particular signature is valid.

## Linux kernel package patch queue

For `qubes-linux-kernel`, check `PatchN:` entries in `kernel.spec.in` on the target branch. `%autopatch -p1` applies them, not the legacy `series.conf` (repository guide, 2026-12-29). Check pending PRs for conflicting numbers separately. If the PR lookup fails, the guide alone cannot establish that a number is free.

## Linux Xen driver compile checks

For each tree from the base through each cumulative patch, run `make -C "$kernel_devel" M="$xen_copy" modules` on a copy of `drivers/xen`. Build `events/events_base.o` separately with the same `-C` and `M=` arguments: the Qubes configuration builds it into the kernel, so the modules target misses it. Check both targets at the default warning level and with `W=1`. Verify that the configuration actually includes the objects under review, such as `gntdev-dmabuf.o` in `xen-gntdev.ko`.

Report source and header versions separately. The 2026-12-29 check used Linux 6.18.71 sources with Qubes OS 4.3.2 `kernel-devel` 6.18.51 and its configured compiler. The `include/xen/*.h` files matched, but this was a compile check only. No modules were loaded or run.

## Field types in standalone C tests

Use the production enum declaration rather than an `int` stand-in. In the 2027-01-01 review of a proposed `qubes-core-libvirt` change, the unknown-value test passed with an `int` field but failed with `virDomainEmulatorType`. GCC on x86-64 treated that enum as unsigned and removed the negative check after assignment. Check a parser’s signed return value before assigning it to the enum, and test rejection with the real field type.

For a standalone driver test, match the kernel field’s width and signedness. The 2026-12-29 review of a proposed Xen change noted that `irq_info.refcnt` is a signed `short`. A wider mock can hide overflow. Check that a rejected increment at `SHRT_MAX` leaves the count unchanged.

## Xen package patch queues

Check each target branch separately. The 2026-12-29 checks on `main` and `release4.3` used `rpmbuild -bp --fuzz=0` for `qubes-vmm-xen` and `quilt push -a` with `qemu/patches/series` for `qubes-vmm-xen-stubdom-linux`. These check whether the downstream patches apply. Report the upstream Xen `-Werror` build separately. Neither check establishes that the downstream packages built or ran.

For replacement patches, check the spec’s patch tool on the release sources in package order. On 2027-01-01 a proposed Xen 4.19 replacement described as applying cleanly failed with GNU `patch -p1`, the tool used by `%autosetup -p1` in `xen.spec.in`. A check with a different tool doesn’t establish that RPM `%prep` succeeds.

## Checking a split patch series

A matching final tree doesn't verify the split. Compare `git log --stat <base>..HEAD` with “Commit layout” in [[reference/human-explicit-full.md]] and the writer’s file list, including binaries. On 2026-12-27 one fix included test changes despite a separate test commit. A test commit contained two unreported `__pycache__/*.pyc` files despite a clean working tree and passing tests. For exported series see “Patch exports” in [[notes/facts/public-ops-publishing.md]].

For each series marked independent in `trees.json` and the README, apply **only that series** with `git am` on a fresh checkout of its declared base and run its tests. In a 2026-12-30 `qubes-core-admin` review, the second boot-mode series depended on test helpers introduced by the first. Its test patch failed to apply on the base. Make the tests self-contained or document the dependency in both files and verify the stack in order.

For a fix followed by a regression-test commit, check the worktree before each of three runs:

1. **Base plus the test commit only.** Follow the documented setup on a clean base. Verify the intended assertions fail, not setup. In `qubes-anaconda` (2026-12-28), the test saved its “before” tree only when it found the fix in the RPM patch queue. Using the full unmodified queue for both snapshots when the fix was absent let the test reach the “after” assertions. In `qubes-lorax-templates` (2026-12-29), the instructions omitted `@ISOLABEL@` substitution, so the base build stopped before image creation. Don’t reuse a rendered fixture.
2. **Clean fix commit.** Run imports, lint and the existing suite. Include required import stubs and updates to existing assertions in the fix. In a Whonix add-on review (2026-12-27), stubs arrived a commit late, hiding import and lint failures.
3. **Full PR head.** Run the suite with the new regression test. In core-admin#1069 (2026-12-27), copying that test into the fix checkout repeated the head run and left the intermediate commit untested.

Capture pytest’s own exit status before filtering output. For a passing run, require status 0 and evidence the intended tests ran. Reject collection errors and empty runs. In the 2026-12-31 `qubes-app-u2f` review, `grep '^FAILED'` found nothing after an import error, so both base and patched checks appeared to pass. Check that `VERIFY_PYTHON` can import `fido2` and `pytest_asyncio` before running this suite.

For the unpatched pytest run, require exit status 1 **and** evidence that the named test failed at the intended assertion. Keep import errors visible. On 2026-12-30, running `verify.sh` without the writer’s `EXTRA_PYTHONPATH` exposed a missing `ansible_runner` import in `qubes-desktop-linux-manager`. Pytest exited 4 before collecting any tests, but the harness counted any nonzero status as the expected failure.

For compiled regression tests, require a successful build on both trees before comparing runtime results. The 2026-12-31 Wave 46 review called for bundling the required `qubes-gui-common` and `qubes-linux-utils` headers. Run the build separately from the expected-failure check so a missing header cannot count as a failing assertion on the base.

For packaging changes, check which binary the test actually runs. In `qubes-linux-pvgrub2` (2026-12-29), host `grub2-emu` tested unchanged configuration, never ran the patched Xen code and passed identically on both trees. The reviewer recommended keeping that demonstration in the proof bundle, not shipping it as a regression test. After dropping a test commit, get final review on the reduced tree.

Read each suite’s result even when `verify.sh` ends with `ALL CHECKS AS EXPECTED`. On 2026-12-31, `qubes-builderv2` failed `tests/test_pipeline.py::test_fetch_runs_independently_per_component` on both base and head. The passing `qubes-builderv2-github` tests were a separate suite. Report the shared failure and compare tracebacks before attributing it to network access or treating it as unchanged.

Check file coverage first. On 2026-12-31, `qubes-desktop-linux-manager` passed Black, but mypy checked only `qubes_config`, untouched by the patch. In `qubes-core-admin-client`, both trees had mypy errors and files Black would reformat.

Compare full diagnostics and `black --diff` from identical commands on the base, fix commit and final tree. Equal totals can hide a new error replacing an old one. In the 2026-12-27 `mypy qrexec` diff, only line numbers shifted after a deletion. Report “no new diagnostics”, not a clean pass.

For series approval, see the 2026-12-30 overall verdict examples in [[notes/facts/public-ops-publishing.md]].

## Qt tests with host side effects

Before running either the base or the patched tests, replace host power commands with a recording mock where the application calls them. Keep the mock active through queued callbacks and teardown. Run without permission to power off the host. Xvfb and Qt’s offscreen mode isolate the display, not system commands.

In the 2027-01-01 `qubes-manager` review, the backup cancellation error opened a warning dialog. Its nested event loop delivered the worker’s `finished` signal before the proposed disconnect. Cover both successful and failed cancellation with the shutdown option selected. A dialog stub that returns immediately misses this case. Also test delayed delivery: let the worker finish with `BackupThread.wait()` before `reject()` so the signal is already queued when cancellation disconnects it. Process queued events and check the mock for unwanted calls, never the host’s power state.

## Shell test doubles and exit status

Run the test with the caller’s shell options and preserve the real command’s arguments and exit status in the stub. In the 2026-12-31 `tb-updater` review, a `safe-rm` stub added `-f`, so a second cleanup of the same file passed in the test but stopped the caller under `set -e`. Check that the caller reaches its expected return, not just that cleanup removed the file.

## GLib error assertions

For a boolean GLib call with a `GError **` output, start with `GError *error = NULL` and assert both the expected return value and the error state: no error on success, a populated error on failure. The 2026-12-30 `qubes-libdnf` harness passed despite a non-Debian fixture without `VERSION_ID` returning `FALSE` with no error. It checked only the return value.

## Temporary files in before-and-after tests

Pytest’s `--basetemp` controls `tmp_path`, not application calls to `tempfile.mkdtemp()`. In the 2026-12-30 `qubes-core-admin-linux` review, the expected failure on unpatched `QubeConnection.transfer_agent()` left archive directories in the caller’s temp directory even though `verify.sh` exited zero. Set `TMPDIR` to a private directory the harness cleans up for that pytest subprocess only. A global override can make unrelated Unix socket paths too long. Run the harness with a fresh caller `TMPDIR` and check that it’s empty afterward.

If a test mounts over `/tmp`, keep fixtures it still needs outside that tree. Check that symlink targets resolve inside the test namespace after mounting, before running either build. In the 2026-12-30 `security-misc` review, the mount hid a target created under `/tmp` when the harness used its default temporary directory. The unpatched check passed unexpectedly and `verify.sh` rejected the run. Test both the default and a custom `VERIFY_TMP` outside `/tmp`.

## qubes-vhost-frontend socket fixtures

Run the mock backend test with a long `TMPDIR` and check cleanup after a failed assertion. The 2026-12-30 review found that joining a PID-based socket name to `std::env::temp_dir()` could exceed the Unix socket path limit. Use a short, private temporary directory independent of `TMPDIR`. Keep its cleanup guard alive through the test so unwinding removes the socket too.

## qubes-core-admin policy tests

`qubes/tests/ext_admin.py` review (2026-12-27): Policy tests also run from installed packages. Resolve the checkout's `qubes-rpc-policy/<file>` first and fall back to `/etc/qubes/policy.d/<file>` only when the checkout file is absent. A checkout-only pass doesn't verify the installed layout.

Check both paths without changing host policy. The reviewer copied `qubes/` into a scratch `site-packages/` without the checkout policy directory and used a private mount namespace with an overlay for `/etc`. With no installed file, the error named the expected installed path. With the base file the regression test failed, and with the patched file it passed. The patched checkout also passed with the base file installed, confirming checkout precedence. For restore tests, include a normally allowed feature such as `gui` as a positive control.

For direct `qubesd` tests, an empty reply alone doesn't prove a denial. On 2026-12-28 a Whonix add-on test returned empty replies even for allowed controls and exited zero. After the harness was corrected, allowed calls succeeded and each empty reply matched a `permission denied` entry in the service journal. Match the operation, source, destination and test interval. Report this as daemon behavior, not an end-to-end test of the guest's qrexec policy path.

## Resetting inherited audio and GUI defaults

Before making a test qube (`test-gui-audio` in W10-5-01) the default GUI and audio provider, set its own `guivm` and `audiovm` to `dom0` in both the fixture and the written steps. Otherwise it can inherit itself. The 2026-12-28 review reported that qubes-core-admin `v4.3.54` and later, including the reviewed `main`, reject the `default_guivm` change with “Loops in guivm are unsupported”.

Distinguish the caller from the target when describing protected tags. In the reviewed `main`, `fire_event_for_permission()` sends the event to `self.src`, so `on_tag_set_or_remove` checks the caller. It blocks non-dom0 callers from changing protected tags but allows `qvm-tags` in dom0 to remove them from another qube. The live-tested `v4.3.51` lacked the `guivm-` and `audiovm-` prefix protections added in `v4.3.54`.

Check derived state, not just the global preference. In the 2026-12-28 test of `qubes-core-dom0` 4.3.51-1, `qubes-prefs --default` restored `default_audiovm` and `default_guivm` to dom0, but an inheriting qube retained the previous service tags and audio domain ID. Check its `audiovm-*` and `guivm-*` tags and QubesDB `/qubes-audio-domain-xid` immediately after reset. For dom0 the expected tags are `audiovm-dom0` and `guivm-dom0`, with audio ID `0`. Include a second qube with explicit overrides and verify its tags stay unchanged.

## qubes-core-admin feature events

Keep a finite negative `preload-dispvm-delay` as a valid control when testing rejection of `nan`, `inf` and `-inf`. In the core-admin tree reviewed on 2026-12-30, a negative delay defers replenishment until the preloaded disposable pool is empty (`qubes/vm/dispvm.py`, `qubes/tests/integ/dispvm_perf.py`).

When adding module-level helpers to `qubes/tests/__init__.py`, place them after the entire `TestEmitter` class. On 2026-12-30 a helper inserted between methods silently turned `fire_event_async` into a nested function. Check `'fire_event_async' in qubes.tests.TestEmitter.__dict__` on base and head, then await the method and check that the emitter records the event in `fired_events`.

In fixtures and reproduction steps, name the qube class that owns each feature. A `TemplateVM` has no `template` property. Distinguish the installed `TemplateVM` from the `AppVM` based on it that serves as a disposable template. A 2026-12-27 Whonix review caught this mix-up after both style and rendering checks passed.

Test setting a value, setting an empty string and removing a feature separately. In the 2026-12-27 review, `qvm-features --unset` used `admin.vm.feature.Remove`, which fired `domain-feature-delete:<key>` with `feature` but no `value` or `oldvalue`. A set-only test doesn't cover removal. If a handler serves both events, apply the unchanged-value shortcut only to sets: on delete, both missing arguments can default to `None`.

For Whonix feature handlers, include a fresh template install as a positive control. In the installer reviewed on 2026-12-27, `qvm_template_postprocess.py` set `qrexec` before starting the template and running `qubes.PostInstall`. A fixture that starts with an empty feature map misses that ordering. Check that the installed template receives its expected Whonix features.

Keep device discovery, attachment and automatic feature registration separate in test reports. On 2026-12-28 the Qubes 4.3.2 webcam test listed a `vivid` virtual camera, but listing it did not establish that attachment worked. The retry script was set to supply `supported-rpc.qvc.*` features manually after installing `qubes-video-companion` in running AppVMs. Even a successful attachment under those conditions would not show that a normal boot registered the features or that physical hardware was tested.

## Restoring test qube features

On 2026-12-28, `qubes-core-admin-client` 4.3.35 raised `AttributeError` during cleanup because `vm.features` has no `pop`. Record each key’s presence and value before the first run. In `finally`, restore existing values (including empty strings) and use `del vm.features[key]` for keys the test added. Read the features back against the original snapshot before retrying. A retry can otherwise treat leftover test values as the baseline. The source file hash matched and SSH returned zero even when feature cleanup failed, so check the inner test exit status separately.

## qubes-core-admin-client backup restore compatibility

Reviews on 2026-12-27 caught regressions in two proposed patches, not in a released version. Keep these positive controls for restore changes:

- Run the restore tests as an unprivileged user, like GitLab's `gitlab-runner`. Keep even placeholder archive paths inside the test's `TemporaryDirectory`. In a proposed test, the helper passed the parent of `/backup/location` as `tmpdir` to `BackupRestore`. Setup tried to create `/backup`, which worked as root but failed before the assertion as a regular user.
- For synthetic `tarfile.TarInfo` directories, set a traversable mode such as `0o755` explicitly. Root can mask missing directory search permission. If a restore assertion fails or an output file is missing, check the worker log for an earlier permission error and rerun as a regular user before blaming production code.
- Test counts: use the runner summary, not the wrapper’s success message. Python `unittest` includes skips in `Ran N tests`. On 2026-12-31, `Ran 55 tests` with `OK (skipped=2)` meant 53 passed and 2 skipped, not 55 passes. On 2026-12-27, qubes-core-admin-client#573 ran 942 tests with 2 failures, 1 error, 5 skips and 2 expected failures, not 939 clean passes. A run on the combined PR head does not establish a separate pass for the production commit.
- In addition to the restore unit tests, run `qubesadmin/tests/backup/backupcompatibility.py` with `ENABLE_SLOW_TESTS=1` to include the slow integration cases. Report the slow cases as a subset of the backup suite, not the whole suite. The 2026-12-29 review counted 51 backup tests including 20 slow compatibility cases, plus 20 separate `qvm_backup` and `qvm_backup_restore` tool tests.
- Restore valid compressed single-file and directory archives with real GNU `tar` and `gzip`. Check the final argument order: `--use-compress-program` must precede `--` or GNU `tar` treats it as a member name.
- Restore valid multi-file v2 and v3 backups and check the contents beyond the first file. A single-file test misses errors when advancing to the next entry.
- For live comparisons, record the installed RPM and hash `qubesadmin/backup/restore.py` before testing. On 2026-12-29 the Qubes 4.3.2 lab’s `python3-qubesadmin-4.3.35-1.fc41` file differed from upstream `main`, and dom0 lacked `patch`. Check prerequisites first. Compare stock with the same release plus only the reviewed change, not a replacement from `main`. Verify the stock hash again after cleanup, even if setup failed.
- For a Qubes 4.3.2 backup, account for concatenated tar streams when listing the outer archive. A reader that stops at the first end marker can show only `backup-header`. Check the listing with GNU `tar -itf <backup>` and stop if expected members are missing. On 2026-12-27 fixture creation failed, but the script continued and reported a restore error for a nonexistent input. That was a setup failure, not a restore result.
- Check each setup step independently of the final exit code. On 2026-12-27 the script exited successfully after cleanup even when fixture creation failed. Switching from stdin to a passphrase file produced the same failure, so the first run did not establish an input-channel problem.
- Check each VM’s verification messages, not just the process exit status. On 2026-12-29, `qvm-backup-restore --verify-only` on Qubes 4.3.2 returned zero and printed `Done` after logging a verification failure for the selected VM. Report the command status and the per-VM result separately.
- Distinguish VM recreation from file recovery. On Qubes 4.3.2, `--verify-only` and restore both succeeded and `qvm-check` confirmed the VM existed, but the log reported `0 to restore`. To claim that nonempty data survived, include a known file in the test backup and compare its restored contents.
- For nested backup chunks, keep a valid nested path as a control and test symlink rejection separately for the parent directory and the final filename. `O_NOFOLLOW` on the full path protects only the last component. Check that verification and restore both leave the target unchanged. See the 2026-12-29 review suggestion in [[people/demimarie/observations.md]].
- When testing `launch_scrypt` with `scrypt 1.3.2`, omit the output filename for stdout. Contrary to the wrapper's docstring at review time, an explicit `-` in the output position creates a file named `-`.

## Salt state fixtures for qubes-mgmt-salt-dom0-qvm

In the 2026-12-30 review, `qvm.template_installed` called `qvm.check` as a Salt state (`cli_mode=False`, no `__pub_fun`). That path returns `qubes_utils.Status`, an `argparse.Namespace` subclass with `.passed()`, not a mapping. Use the real object or a non-mapping double with that method. A dict mock hides the `TypeError` from wrapping the result in `Status(**result)`. Check the call mode in `qubes-mgmt-salt-base/_modules/module_utils.py` and the type in `_utils/qubes_utils.py` before changing the caller.

## Test packaging: qubes-core-agent-linux, input-proxy and split-gpg

The 2026-12-30 review found that `make install-vm` installs every `qubesagent/*.py` via `setup.py`, including new test modules. Compare the staged files with `%files` in `rpm_spec/core-agent.spec.in`. The reviewed series added `%{python3_sitelib}/qubesagent/test_<name>.py*` in the same commit as each module. Where pending patches edit the same list, check `git am` in both orders.

For tests that need files outside `qubesagent/`, guard the class with `unittest.skipUnless` on the required path. Run the tests in the checkout and again with only `qubesagent/` copied outside it. Verify that the tests actually run in the checkout and skip in the isolated copy. Both runs can exit zero.

The same installed-copy check applies to `qubes-app-linux-input-proxy`. The dom0 RPM includes `qubesinputproxy/test_receiver.py`. Guard trigger tests that require the source tree, not the entire module (2026-12-30 review).

In `qubes-app-linux-split-gpg`, `tests/Makefile` installs every top-level `tests/test_*.py`, but the RPM and Debian manifests reviewed on 2026-12-30 listed only `test_evolution.py` and `test_thunderbird.py`. Keep checkout-only tests in `tests/unit/` and adjust their source-root lookup and runner paths. Stage `make -C tests install-vm DESTDIR="${scratch:?}"` with `scratch` set to the absolute path of an empty temporary directory and compare `usr/lib/qubes-gpg-split/` against both manifests. Passing unit tests won’t catch an extra unowned file.

## qubes-core-agent-linux dual-stack DNS tests

For `qubesagent/firewall.py`’s `resolve_dns()`, test a CNAME pointing to an IPv4-only host. The 2026-12-30 review reported that `getaddrinfo(..., AF_INET6)` can return `EAI_NONAME` on glibc and musl. A fixture that only raises `EAI_NODATA` misses this case. Check that the successful IPv4 answer survives the IPv6 lookup failure, and test failure of both families separately.

## qubes-core-qrexec policy tests

A denial test can pass for the wrong reason. In a 2026-12-27 review, `policy.set_deny()` made the expected denial independent of whether the parser received the requested source. Use a fixture that allows the ordinary request. Check that the test fails if the argument under test is omitted. Distinguish a policy denial from a command-line usage error.

When a rule match and fallthrough can yield the same final decision, also assert which rule `policy.find_matching_rule(req)` selects. In a 2026-12-27 qrexec review, a source with no default disposable could produce `AccessDenied` either way. The exception alone did not verify rule selection.

For table-driven regressions, give each row a named `self.subTest(...)` or a separate parametrized test. Run the new tests on the unmodified base and the fixed tree. Check that each claimed regression fails for the expected reason on base and passes after the fix. Report controls separately. In a 2026-12-27 qrexec review, a failing loop hid a row that already passed on base because its fixture excluded the target before the rule under test ran.

## qubes-gui-daemon Fedora 41 builds

The Qubes R4.3 builder on 2026-12-28 had `qubes-gui-common-devel` but lacked `<qubes/pure.h>` for `xside.c`. The header source is `qubes-linux-utils/qrexec-lib/pure.h`. Check the package provider in the target repositories. The successful `qubes-guid` build linked with `-lqubes-pure` and resolved `libqubes-pure.so.0`, so copying the header alone is not enough.

Check the package installation log before trusting a build for dom0. DNF reported skipped OpenPGP checks for eight packages from `qubes-dom0-r4.3`. A successful link, matching transfer hashes and resolved libraries do not authenticate the inputs. Rebuild with verified packages before using such artifacts in dom0.

## qubes-gui-daemon clipboard test isolation

A 2026-12-27 review caught a proposed test writing to the live dom0 or GuiVM clipboard paths under `/run/qubes` and `/var/run/qubes`. Run as an unprivileged user and redirect the test and its child processes to a private temporary directory for the clipboard and all companion files. Clean up even on failure. Assert the test driver's exact expected exit status (`check=True` when zero is required), even when the operation under test should fail. Verify lock release before process exit, since exit itself can release the lock.

After trimming table-driven tests, match each case claimed in the commit message and test summary against the final table and run results. On 2026-12-27 all eight remaining clipboard subtests passed, but the summary still listed ten. Trimming had removed the equal-timestamp case and the failed copy with a stale timestamp.

## QubesDB and qrexec Linux builds

Select `qubes-core-vchan-xen/vchan/libvchan.h` explicitly for Linux. A first-match search for `libvchan.h` picked the Windows header. Check the compiler, `make` and Xen library versions inside the builder rather than relying on the image name.

On 2026-12-27 the builder had `libxenvchan.so.4.21`, but the Qubes 4.3.2 dom0 copy of `libvchan-xen.so.1` needed `libxenvchan.so.4.19` and `libxenctrl.so.4.19`. Both daemons linked with `--allow-shlib-undefined`, which deferred that dependency check. Report this as a build only. The executable's `NEEDED` list does not establish that the target can resolve the indirect dependencies or that the daemon ran.

## Windows driver I/O mocks

In the 2026-12-29 `xenvbd` review, the test stub for `MmMapLockedPagesSpecifyCache` returned a fresh buffer unrelated to the original pages. The harness also omitted request completion. A clean sanitizer run could not establish that the right bytes moved. For read and write tests, make the mapped view share the fixture’s backing pages at the specified offset. Run through completion and compare the requested byte range at the destination with the original source data.

The 2026-12-29 re-review confirmed that the Linux mock used `memfd_create` and `mmap(..., MAP_SHARED, ...)` to give the fixture and driver views of the same pages, with a trailing `PROT_NONE` guard page. It exercised the real `__BlkifRingCompleteResponse` on multi-segment reads and writes. The reviewer accepted the mapping correction but still requested changes to the harness and driver.

## qubes-core-qubesdb Windows build

Cross-compile changes to `daemon/db-daemon.c` for Windows even when only Linux behavior changed. Keep Linux-only static helpers under the same `#ifndef _WIN32` guard as their callers. The Windows build treats warnings as errors. On 2026-12-27 a helper outside the guard passed Linux tests but was unused on Windows.

Compare the base, fix commit and final tree with the same flags per file. The 2026-12-27 cross-compile used real headers from `qubes-windows-utils` and `qubes-core-vchan-xen/windows/include/libvchan.h`. For `daemon/db-daemon.c`, `x86_64-w64-mingw32-gcc -DUNICODE -D_UNICODE -Wall -Werror -Wno-unused-variable` passed on all three trees. Keep the suppression local to that file: `daemon/db-cmds.c` passed with `-Wall -Werror` and `daemon/buffer.c` with `-Wall -Wextra -Werror`. Report the suppressed pre-existing warning explicitly. This comparison is not a clean Windows CI run.
