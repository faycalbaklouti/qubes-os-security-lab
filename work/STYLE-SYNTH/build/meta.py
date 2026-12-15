# Per-repository header facts for the normalized guides, taken from each
# lane guide's sections 2-3 (and the docs lane for the four docs repositories).
NONE_FIX = "none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS"
NO_LINT = "none in CI"


def qb(comp, *dists):
    d = " ".join("-d %s" % x for x in (dists or ("host-fc41",)))
    return "`./qb -c %s %s package fetch prep build`" % (comp, d)


META = {
    # agent-dom0
    "qubes-antievilmaid": dict(
        test="none in the repository; boot real hardware with a TPM and TXT",
        lint="`cd sbin/ && shellcheck -s bash * ../etc/anti-evil-maid.conf`; `cd 90anti-evil-maid/ && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*`",
        reuse="`sbin/anti-evil-maid-lib` (constants, `log()`, `getparams()`, the TPM 1.2 and 2.0 helpers); extend it instead of copying code into a script",
        fixtures="none: test on hardware with a TPM and TXT"),
    "qubes-core-admin-linux": dict(
        test="`PYTHONPATH=~/core-admin-client ./run-tests.sh` (pytest on `vmupdate/tests`)",
        lint="`black -l80 --check --diff vmupdate`; `pylint-3 vmupdate`; `mypy --install-types --non-interactive --ignore-missing-imports vmupdate`",
        reuse="`QubeConnection._limited_lines()` and `_read_limited()` with `MAX_LINE_BYTES`, `MAX_OUTPUT_LINES`, `MAX_OUTPUT_BYTES`; `ProcessResult.sanitize_output`; `vm.run_with_args()` and `qubesadmin.utils.encode_for_vmexec()`; libqubes-rpc-filecopy (`set_size_limit()`) in C",
        fixtures="`vmupdate/tests/conftest.py` (`TestApp`, `TestVM`, `generate_vm_variations`, `test_qapp`) with `@patch`"),
    "qubes-core-agent-linux": dict(
        test="`./run-tests` (builds `qubes-rpc`, then `python3 -m coverage run -m unittest discover -p 'test_*.py' -v`)",
        lint="`shellcheck -e SC1117 $(grep -l '^#!/bin/\\(ba\\)\\?sh' $(git ls-files))`",
        reuse="libqubes-pure `qubes_pure_*` validators and libqubes-rpc-filecopy (`qfile_pack_init`, `set_size_limit`, `do_unpack_ext`) in C; the bounded-read, strict-ASCII, full-match pattern of `qubes-sync-clock` for data from other qubes",
        fixtures="`unittest.TestCase` classes in `qubesagent/test_*.py` with `unittest.mock.patch`; a new test file is also listed in `rpm_spec/core-agent.spec.in`; cross-qube behaviour goes in qubes-core-admin `qubes/tests/integ/`"),
    "qubes-dist-upgrade": dict(
        test="none in CI; the openQA `release_upgrade` job is the real test",
        lint="none in CI (`shellcheck qubes-dist-upgrade.sh scripts/*.sh` locally; 8 findings exist on `main`)",
        reuse="`confirm()`, `update_prechecks()`, `shutdown_nonessential_vms()`, `boot_backup()`/`cleanup_boot_backup()`, `restore_rpmsave_policy()` and the trap `error_handler()`; release-specific code stays in its release script",
        fixtures="none: openQA `release_upgrade`"),
    "qubes-fwupd": dict(
        test="`cd contrib/qubes && python3 -m unittest -v test.test_qubes_fwupdmgr` (not run in CI)",
        lint=NO_LINT,
        reuse="the checks in the patch queue for what the UpdateVM sends (PKCS#7 metadata check with `openssl`); code changes go through the patches, applied by `%autosetup`",
        fixtures="upstream `contrib/qubes/test`, changed through the same patch as the code"),
    "qubes-tpm-extra": dict(
        test="none; test on hardware with the matching TPM",
        lint=NO_LINT,
        reuse="keep each script's shell (`#!/bin/sh` or bash with `set -e -o pipefail`); follow the helpers of qubes-antievilmaid",
        fixtures="none"),
    "qubes-trousers-changer": dict(
        test="none; on hardware: identify, migrate, then seal and unseal",
        lint=NO_LINT,
        reuse="the `log()` and `hex()` helpers shared with `anti-evil-maid-lib`",
        fixtures="none"),
    "qubes-video-companion": dict(
        test="integration tests `tests/qvctests/integ.py` (`qubes.tests.extra` entry point, run by openQA)",
        lint="`shellcheck -x -e SC1117 $(grep -l '^#!/bin/\\(ba\\)\\?sh' $(git ls-files))`; `PYTHONPATH=ci/test-packages pylint-3 sender receiver scripts`",
        reuse="full-match regexes on `untrusted_qdb` values in `core3ext`; new-format policy files that name dom0 explicitly",
        fixtures="`ci/test-packages/` stubs (`qubesdb.py`) for pylint; `tests/qvctests/integ.py`"),
    # apps
    "qubes-app-linux-gpg-sign": dict(
        test="none; build with `make clean all`, then `printf data | /etc/qubes-rpc/qubes.GpgArmorSign <FPR>` in a key qube",
        lint=NO_LINT,
        reuse="keep the `/* sanitize start */` and `/* sanitize end */` markers around the checks; `untrusted_arg` and `untrusted_uid` until validated",
        fixtures="none"),
    "qubes-app-linux-img-converter": dict(
        test="none here; the library's tests run in qubes-linux-utils (`python3 -m coverage run -m unittest discover -v imgconverter -p test.py`)",
        lint=NO_LINT,
        reuse="`qubesimgconverter.Image.get_through_dvm()` and `Image.get_from_vm()`; new checks on image data go into the library in qubes-linux-utils",
        fixtures="none here; `imgconverter/qubesimgconverter/test.py` in qubes-linux-utils"),
    "qubes-app-linux-input-proxy": dict(
        test="integration tests `qubesinputproxy/tests.py` (`TC_00_InputProxy`, `TC_01_InputProxyExclude`, `qubes.tests.extra`); build `make -C src`",
        lint=NO_LINT,
        reuse="`read_all()` and `write_all()` in `src/common.[ch]`; the wire structs in `src/protocol.h`",
        fixtures="`TC_00_InputProxy` cases; the libFuzzer harness in `fuzz/` with its seed corpus"),
    "qubes-app-linux-pdf-converter": dict(
        test="`python3 -m coverage run -m unittest discover -p test_\\*.py -v -s qubespdfconverter -t .`",
        lint="`python3 -m pylint --rcfile=.pylintrc qubespdfconverter`",
        reuse="`_dim()` with `MAX_IMG_WIDTH`/`MAX_IMG_HEIGHT`, `recvline()` for lines from the disposable",
        fixtures="unit tests `qubespdfconverter/tests/test_*.py`; integration `qubespdfconverter/tests/integ.py` (`TC_00_PDFConverter`)"),
    "qubes-app-linux-snapd-helper": dict(
        test="none; by hand in a Fedora and a Debian template-based qube",
        lint=NO_LINT,
        reuse="follow the existing units and scripts",
        fixtures="none"),
    "qubes-app-linux-split-gpg": dict(
        test="integration tests `tests/splitgpg/tests.py` in a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v splitgpg.tests/TC_00_Direct_<template>`; build `make -C src` (`-Werror`)",
        lint=NO_LINT,
        reuse="`validate_fd_argument()`, `sanitize_string_from_vm()`, `parse_options()`; a new gpg option is three lines in the tables of `src/gpg-common.h`",
        fixtures="`TC_00_Direct` tests that run the client in the frontend qube (`self.frontend.run(...)`)"),
    "qubes-app-linux-split-gpg2": dict(
        test="`./run-tests.sh --coverage` (`python3 -m unittest discover -p test_\\*.py -v -s splitgpg2 -t .`)",
        lint="`pylint splitgpg2`; `mypy --strict splitgpg2`",
        reuse="`sanitize_int()`, the anchored bytes regexes and the `Filtered` exception in `splitgpg2/__init__.py`",
        fixtures="`splitgpg2/test_*.py`; integration tests `splitgpg2tests/tests.py`"),
    "qubes-app-linux-split-ssh": dict(
        test="integration tests `tests/splitssh/tests.py` (`TC_00_Direct`, `qubes.tests.extra`)",
        lint="none in CI (`shellcheck -x src/* qubes-rpc/qubes.SshAgent` locally, no new findings)",
        reuse="the argument check at the top of `qubes-rpc/qubes.SshAgent`",
        fixtures="`TC_00_Direct`"),
    "qubes-app-linux-usb-proxy": dict(
        test="`sudo -E python3 -m qubes.tests.run -v qubesusbproxy.tests/TC_30_USBProxy_core3` in a test dom0 (needs qubes-core-admin on `PYTHONPATH` elsewhere)",
        lint="`mypy --install-types --non-interactive --ignore-missing-imports --junit-xml mypy.xml qubesusbproxy`",
        reuse="`self._sanitize(untrusted, safe_chars=...)`, `qubes.utils.sanitize_stderr_for_log`, the cache and attach helpers in `qubesusbproxy/utils.py`, the `QubesUSBException` family",
        fixtures="`TC_30_USBProxy_core3` with the fakes `TestVM` and `TestQubesDB`, `mock.patch` and `AsyncMock`; integration `TC_00_USBProxy`, `TC_20_USBProxy_core3`"),
    "qubes-app-shutdown-idle": dict(
        test="`xvfb-run python3 -m coverage run -m unittest discover -v`",
        lint=NO_LINT,
        reuse="the `IdleWatcher` interface",
        fixtures="`MonitorTest` with a fake `IdleWatcher`"),
    "qubes-app-thunderbird": dict(
        test="none; install the built package in a template and use it in Thunderbird",
        lint=NO_LINT, reuse="follow the existing extension code", fixtures="none"),
    "qubes-app-u2f": dict(
        test="`./run-tests.sh` (`python3 -m coverage run -m pytest -vv qubesctap/tests`; needs pytest-asyncio)",
        lint="`python3 -m pylint --rcfile=.pylintrc qubesctap`; `mypy qubesctap`",
        reuse="the request and response wrappers in `qubesctap/protocol.py` (`RequestWrapper.from_bytes(untrusted_data, ...)`)",
        fixtures="`qubesctap/tests/test_*.py` that feed bytes through the real parser (`test_protocol.py`)"),
    "qubes-app-yubikey": dict(
        test="none; by hand in dom0 with the package installed",
        lint="`shellcheck bin/yk-auth`", reuse="follow `bin/yk-auth`", fixtures="none"),
    # build-ci
    "openqa-tests-qubesos": dict(
        test="the affected openQA job (an `openQArun` comment on the PR, or a private openQA instance)",
        lint=NO_LINT,
        reuse="`assert_script_run`, `script_run`, `script_output`, `$self->save_and_upload_log(...)`, `upload_logs(..., failok => 1)` and `post_fail_hook` in `lib/installedtest.pm`",
        fixtures="the existing test modules and `lib/` helpers"),
    "qubes-builder": dict(
        test="retired: the legacy builder is no longer used", lint=NO_LINT,
        reuse="n/a (send changes to qubes-builderv2)", fixtures="n/a"),
    "qubes-builder-archlinux": dict(
        test="`./qb -c builder-archlinux -t archlinux template all` (template build), then boot the template",
        lint=NO_LINT,
        reuse="the stage scripts and helpers of `template_archlinux/` (shared template-content guide)",
        fixtures="none: build and boot the template"),
    "qubes-builder-debian": dict(
        test="a builderv2 template build (`./qb -c builder-debian -t debian-13-xfce template all`), then boot the template",
        lint=NO_LINT,
        reuse="`template_debian/distribution.sh`: `prepareChroot`, `aptInstall`, `installPackages`, `updateDebianSourceList`, `installQubesRepo`/`uninstallQubesRepo`",
        fixtures="none: build and boot the template"),
    "qubes-builder-rpm": dict(
        test="`./qb -c builder-rpm -t fedora-44-xfce template all`, then boot the template",
        lint="`shellcheck -e SC1117 $(grep -l '^#!/bin/\\(ba\\)\\?sh' $(git ls-files))`",
        reuse="`template_rpm/distribution.sh`: `prepareChroot`, `yumConfigRepository`, `yumInstall`, `yumGroupInstall`, `verifyPackages`, `installPackages` (never direct `dnf` calls)",
        fixtures="none: build and boot the template"),
    "qubes-builderv2": dict(
        test="`./run-tests.sh tests/test_functions.py` (pytest-3 with CI's flags); a new module goes into a job's `PYTEST_TARGETS`",
        lint="`black -l80 --check --diff qubesbuilder`; `mypy --install-types --non-interactive qubesbuilder`; `shellcheck -x -e SC1117 $(grep -l '^#!/bin/\\(ba\\)\\?sh' $(git ls-files))`",
        reuse="`fetch/scripts/get-and-verify-source.py` with `VerificationMode`, `qubesbuilder.common.sanitize_line`, `is_filename_valid`, `deep_check`; plugin errors as `<Name>Error(PluginError)`; options through `Config.get()`",
        fixtures="pytest fixtures in `tests/conftest.py`"),
    "qubes-builderv2-github": dict(
        test="`./run-tests.sh \"tests/test_command.py\"`",
        lint="`black -l80 --check --diff .` (shared `.lint`); mypy with qubes-builderv2 on `PYTHONPATH` and `MYPYPATH`",
        reuse="`check_base64` and `validate_upload_component_command` in `utils/parse-command`; `sanitize_line(untrusted_line)` in `rpc-services/qubesbuilder.BuildLog`",
        fixtures="`tests/conftest.py` and the dry-run switch `set_dry_run`"),
    "qubes-continuous-integration": dict(
        test="run a component pipeline with `CI_BRANCH_REF` set to the branch (maintainer-run repository)",
        lint=NO_LINT,
        reuse="the existing `.lint` and `.shellcheck` templates in `common.yml`",
        fixtures="none"),
    "qubes-gentoo": dict(
        test="build and run the package in a Gentoo template (no CI)",
        lint=NO_LINT, reuse="the overlay's ebuild conventions", fixtures="none"),
    "qubes-infrastructure": dict(
        test="the README's `qubesctl` steps on a disposable test system (maintainer-run repository)",
        lint=NO_LINT, reuse="the existing Salt states", fixtures="none"),
    "qubes-infrastructure-mirrors": dict(
        test="run `mkmetalink` or the checker against a real repository directory",
        lint="`black -l80 --check --diff qubesmirror` (shared `.lint`)",
        reuse="the existing `qubesmirror` modules", fixtures="none"),
    "qubes-linux-template-builder": dict(
        test="retired: no current release uses it", lint=NO_LINT,
        reuse="n/a (template work goes to qubes-builderv2 and the builder-* template content)", fixtures="n/a"),
    "qubes-release-configs": dict(
        test="`./qb --builder-conf R4.3/qubes-os-r4.3-templates-itl.yml config get-templates` (maintainer-run repository)",
        lint=NO_LINT, reuse="the existing per-release YAML layout", fixtures="none"),
    "qubes-rpm": dict(
        test="the `smoke-test` job on the `release4.x` branches (old releases only)",
        lint=NO_LINT, reuse="n/a", fixtures="`test.py` on the release branches"),
    "qubes-template-configs": dict(
        test="retired (builder v1)", lint=NO_LINT, reuse="n/a", fixtures="n/a"),
    "qubes-template-kicksecure": dict(
        test="none here; builderv2's template job builds `kicksecure-18`, and changes go to Kicksecure/qubes-template-kicksecure (branch `trixie`)",
        lint=NO_LINT, reuse="the shared template-content guide", fixtures="none"),
    "qubes-template-whonix": dict(
        test="none here; builderv2's template jobs build the Whonix templates from Whonix/qubes-template-whonix (branch `trixie`)",
        lint=NO_LINT, reuse="the shared template-content guide", fixtures="none"),
    "tests-hw-setup": dict(
        test="applied to the test lab with salt-ssh (maintainer-run repository)",
        lint=NO_LINT, reuse="the helper scripts in `states/files/` that the openQA tests call", fixtures="none"),
    # core-admin
    "qubes-core-admin": dict(
        test="`./run-tests qubes/tests/<module>.py -k <name>` (pytest; needs a qubes-core-qrexec checkout beside it)",
        lint="`black -l80 --check --diff qubes`; `PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pylint qubes`; `mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes`",
        reuse="`self.enforce()`, `self.enforce_arg()`, `self.validate_number()`, `self.fire_event_for_permission()`, `self.fire_event_for_filter()`, `qubes.vm.validate_name`, `qubes.utils.sanitize_stderr_for_log`, `vm.untrusted_qdb`, `qubes.exc.*`; one place per piece of state (a timer, a filter) that every caller uses",
        fixtures="the test module of the area and its helpers: `call_mgmt_func` in `qubes/tests/api_admin.py`, `TestQubesDB` in `qubes/tests/vm/qubesvm.py`, `TestVM` and `TC_10_Firewall` in `qubes/tests/firewall.py`; integration tests only on a test machine"),
    "qubes-core-admin-addon-kicksecure": dict(
        test="none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags",
        lint="`PYTHONPATH=test-packages python3 -m pylint qubeskicksecure`",
        reuse="`vm.features.check_with_template()` and the handler patterns of qubes-core-admin-addon-whonix",
        fixtures="`test-packages/qubes/` stubs (pylint only)"),
    "qubes-core-admin-addon-whonix": dict(
        test="none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags and properties",
        lint="`PYTHONPATH=test-packages python3 -m pylint qubeswhonix`",
        reuse="the existing `features-request` handlers (templates may set flags, never clear them) and `vm.features.check_with_template()`",
        fixtures="`test-packages/qubes/` stubs (pylint only); add a stub when using another core-admin class"),
    "qubes-core-admin-client": dict(
        test="`xvfb-run ./run-tests` (unittest discover in `qubesadmin/tests`), or `PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.tools.<module>`; `make -C doc man` for option changes",
        lint="`PYTHONPATH=test-packages python3 -m pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`",
        reuse="`qubesadmin.exc.*`; the shared helpers in `qubesadmin/tools/__init__.py` and `qubesadmin/utils.py`",
        fixtures="`qubesadmin/tests/__init__.py` (`QubesTestCase`, `self.app.expected_calls[...]`); tool tests in `qubesadmin/tests/tools/`"),
    "qubes-core-libvirt": dict(
        test="the RPM build runs libvirt's `%meson_test`; locally `git am` the queue on tag `v<version>`, then `meson setup build && ninja -C build test`",
        lint="none (libvirt style inside the patches)",
        reuse="libvirt's own helpers inside the patches; a new patch gets its `PatchNNNN:` line in `libvirt.spec.in`",
        fixtures="libvirt's test suite"),
    # desktop-ui
    "qubes-artwork": dict(
        test="none; build with the Makefiles and check the images by eye on Qubes OS",
        lint=NO_LINT, reuse="the build helpers in `bin/`", fixtures="none"),
    "qubes-desktop-linux-awesome": dict(
        test="none; build with qubes-builderv2 and run an awesome session in dom0 (CI builds R4.2 only)",
        lint=NO_LINT,
        reuse="add a new function to `qubes.lua.in` instead of changing an existing one; `qvm-ls --raw-data` and standard `.menu` files",
        fixtures="none"),
    "qubes-desktop-linux-common": dict(
        test="`PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m coverage run -m unittest -v qubesappmenus.tests`",
        lint="`PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m pylint qubesappmenus`",
        reuse="the allow-lists `fields_regexp` and `CATEGORIES_WHITELIST` in `qubesappmenus/receive.py`; `qubes.utils.sanitize_stderr_for_log`; extend existing helpers such as `_is_old_path` instead of adding parallel ones",
        fixtures="`qubesappmenus/tests.py` stand-ins `TestVM`, `TestApp`, `TestFeatures` (`TC_00_Appmenus`)"),
    "qubes-desktop-linux-i3": dict(
        test="none; run i3 in dom0 with the built package", lint=NO_LINT,
        reuse="the shared desktop-environment guide (`%settings_replace`)", fixtures="none"),
    "qubes-desktop-linux-i3-settings-qubes": dict(
        test="none; `make rpms`, then run the bar in an i3 session", lint=NO_LINT,
        reuse="the shared desktop-environment guide", fixtures="none"),
    "qubes-desktop-linux-kde": dict(
        test="none; check in a Plasma session on a new and an existing profile", lint=NO_LINT,
        reuse="the shared desktop-environment guide (`%settings_replace` in `%triggerin`)", fixtures="none"),
    "qubes-desktop-linux-manager": dict(
        test="`PYTHONPATH=~/core-admin-client:~/core-qrexec xvfb-run ./run-tests.sh` (pytest)",
        lint="`black -l88 -v --diff --color --check .`; `PYTHONPATH=~/core-admin-client:~/core-qrexec python3 -m pylint --rcfile=.pylintrc qui qubes_config`; mypy on `qubes_config`",
        reuse="`qubes_config/widgets/gtk_utils.py` (`show_error`, `ask_question`, `show_dialog_with_icon`, `load_icon`, `load_theme`, `resize_window_to_reasonable`), `get_feature`/`get_boolean_feature`, `_sanitize_line()` for updater output, `GLib.markup_escape_text()` for any string a qube controls",
        fixtures="`qubes_config/tests/conftest.py` built on core-admin-client's `qubesadmin.tests.mock_app` (`MockQubesComplete`); never `unittest.mock.Mock` for qubes objects"),
    "qubes-desktop-linux-menu": dict(
        test="`PYTHONPATH=~/core-admin-client:~/desktop-linux-manager:~/core-qrexec:. xvfb-run ./run-tests.sh`",
        lint="`black -l80 --check --diff .`; `pylint-3` (shared `.lint`); mypy on `qubes_menu`",
        reuse="`qubes_menu/utils.py`: `run_detached`, `load_icon`, `show_error`, `parse_search`, `text_search`, `highlight_words`, `get_visible_child`, `add_to_feature`, `remove_from_feature`",
        fixtures="`qubes_menu/tests/conftest.py` with `MockQubesComplete`"),
    "qubes-desktop-linux-xfce4": dict(
        test="none; check in an Xfce session on a new and an existing profile", lint=NO_LINT,
        reuse="the numbered migration steps of `update-xfce-config` (add the next step for a new default)",
        fixtures="none"),
    "qubes-desktop-linux-xfce4-xfwm4": dict(
        test="none; build and run xfwm4 in dom0", lint=NO_LINT,
        reuse="the patch series and the shared desktop-environment guide", fixtures="none"),
    "qubes-disk-password-gui": dict(
        test="`xvfb-run pytest -v disk_password_gui` (CI builds R4.1 and R4.2 only)",
        lint="`pylint --rcfile=.pylintrc disk_password_gui`; mypy",
        reuse="the helpers copied from qubes-desktop-linux-manager (`show_error`, `load_icon`); keep them in step with the originals",
        fixtures="`disk_password_gui/tests/test_disk_password_gui.py` (real window under Xvfb, `xdotool`)"),
    "qubes-gnome-software-plugin": dict(
        test="none; `meson setup build && meson compile -C build`", lint=NO_LINT,
        reuse="follow the existing plugin code", fixtures="none"),
    "qubes-manager": dict(
        test="`make ui res && PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run ./run-tests.sh`",
        lint="`PYTHONPATH=~/core-admin-client python3 -m pylint qubesmanager` (no black in CI)",
        reuse="`qubesmanager/utils.py`: `get_feature`, `get_boolean_feature`, `initialize_widget_for_property`, `initialize_widget_with_vms`, `initialize_widget_with_default`, `get_path_from_vm()`; cached `vm.state` over extra Admin API calls",
        fixtures="`qubesmanager/tests/` (pytest-qt) on core-admin-client's mock app"),
    # gui
    "qubes-gui-agent-linux": dict(
        test="build (`make appvm`, `-Werror`) and openQA; no unit tests in the repository",
        lint="none in CI (`shellcheck -x -e SC1117` on edited scripts)",
        reuse="`is_valid_clipboard_string_from_vm()` and `sanitize_string_from_vm()` in `gui-agent/encoding.c`; the helpers in `include/`",
        fixtures="none here; integration tests live in qubes-core-admin"),
    "qubes-gui-agent-xen-hvm-stubdom": dict(
        test="none here; built and tested through qubes-vmm-xen-stubdom-linux", lint=NO_LINT,
        reuse="the `qubesgui_` QEMU hooks in `include/qubes-gui-qemu.h`", fixtures="none"),
    "qubes-gui-daemon": dict(
        test="`PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v` (not run in CI); the C daemon is checked by building (`-Werror`) and a live dom0 run",
        lint="`black -l80 --check --diff qubesguidaemon`",
        reuse="the `untrusted_` handling in `gui-daemon/xside.c` and its validation helpers; `check_xcb_void` in `include/util.h`",
        fixtures="`qubesguidaemon/tests/test_mic.py` (mocks `audiovm.untrusted_qdb`)"),
    "qubes-gui-rust": dict(
        test="`cargo test --workspace` (no CI; dormant since 2023)",
        lint="`cargo clippy` under `#![forbid(clippy::all, missing_docs)]`; rustfmt",
        reuse="`qubes_castable::castable!` and the typed headers (`UntrustedHeader`)",
        fixtures="`VchanMock`/`MockVchan` in `qubes-gui-connection/src/tests.rs`"),
    "qubes-virtgpu-host": dict(
        test="`cargo test` (no CI; work in progress, not yet used in Qubes)",
        lint="`cargo fmt --check` with `rustfmt.toml` (nightly); the workspace lints in `Cargo.toml`",
        reuse="`vm_memory::ByteValued` structs and `virtio_queue` decoding for guest commands",
        fixtures="`virtio_queue::mock::MockSplitQueue` and `vm_memory::GuestMemoryMmap` in `vhost-device-gpu/src/protocol.rs`"),
    # installer
    "qubes-anaconda": dict(
        test=qb("anaconda") + ", then an installer run (or `inst.updates=`)",
        lint="none in CI (`python3 -m py_compile` on touched files)",
        reuse="edit an existing Qubes patch in place to fix it; a new fix is the next numbered patch with its `PatchNNNN:` line",
        fixtures="upstream unit tests, patched inside the patch when practical"),
    "qubes-anaconda-addon": dict(
        test=qb("anaconda-addon") + ", then a first-boot `initial-setup` run (GUI and TUI)",
        lint="none in CI (formatted with black's default 88 columns; `python3 -m py_compile` on touched files)",
        reuse="`BaseQubesTask.run_command` and `to_camel_case`/`CamelCaseWrap` in `utils.py`",
        fixtures="none"),
    "qubes-blivet": dict(
        test=qb("blivet") + "; upstream unit tests from `blivet-3.10.1-tests.tar.gz`",
        lint=NO_LINT, reuse="the numbered patch queue in the spec", fixtures="upstream blivet tests"),
    "qubes-initial-setup": dict(
        test=qb("initial-setup") + ", then a first-boot run on Qubes OS",
        lint=NO_LINT, reuse="the numbered patch queue in the spec", fixtures="none"),
    "qubes-lorax": dict(
        test=qb("lorax", "host-fc37") + " (R4.2 only; R4.3 uses Fedora's lorax)",
        lint=NO_LINT, reuse="the numbered patch queue in the spec", fixtures="none"),
    "qubes-lorax-templates": dict(
        test=qb("lorax-templates") + ", then build an ISO and boot the BIOS and UEFI menus",
        lint=NO_LINT, reuse="the existing Mako templates and GRUB entries", fixtures="none"),
    "qubes-pykickstart": dict(
        test=qb("pykickstart") + "; `rpmbuild -ba --with runtests pykickstart.spec` runs upstream's tests",
        lint=NO_LINT, reuse="`git format-patch` patches in upstream style", fixtures="upstream `make test-no-coverage`"),
    # management
    "qubes-ansible": dict(
        test="`pytest -vvv tests/qubes/` in dom0 or the management qube (CI wraps it in `coverage run`)",
        lint="`black -l80 -v --diff --color --check --extend-exclude artifacts/ .`; `antsibull-docs` for the docs",
        reuse="`plugins/module_utils/qubes_module_*.py`; `self.module.fail_json(msg=...)` and `exit_json(...)`; catch `qubesadmin.exc.*`",
        fixtures="`tests/qubes/ansible_test_utils.py` (`run_module_*`), `tests/qubes/ansible_module_test_utils.py` (`patch_module_args`), `request.node.mark_vm_created(vmname)`"),
    "qubes-ansible-collections": dict(
        test="`sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci`, then `tests/cleanup.yml`",
        lint="`yamllint .`; `ansible-lint`; `shellcheck -x -e SC1117` on shell scripts",
        reuse="`ansible.builtin.assert` with a clear `fail_msg` for every variable; `collections: [qubesos.setup]` with short role names",
        fixtures="`tests/setup.yml`, `verify-<feature>.yml`, `cleanup.yml`"),
    "qubes-mgmt-salt": dict(
        test="none in CI; `sudo qubesctl --show-output state.sls <state> test=True` in a scratch dom0",
        lint="none in CI (`pylint --rcfile=.pylintrc qubessalt qubesctl ssh-wrapper` and `shellcheck -x -e SC1117 qubes.SaltLinuxVM` locally)",
        reuse="the existing runner and `qubesctl` code paths", fixtures="none"),
    "qubes-mgmt-salt-base": dict(
        test="none in CI; `sudo qubesctl saltutil.clear_cache && sudo qubesctl saltutil.sync_all refresh=true`, then the state",
        lint="none in CI (`pylint --rcfile=.pylintrc _grains _modules _pillar _states _utils` locally)",
        reuse="`ModuleBase.run()` in `_modules/module_utils.py`, `Status`, `coerce_to_list`",
        fixtures="none"),
    "qubes-mgmt-salt-base-config": dict(
        test="`sudo qubesctl --dom0-only state.sls qubes.directories test=True` in a scratch dom0 (CI targets R4.1/R4.2)",
        lint=NO_LINT, reuse="`pillar/vmtype.jinja`", fixtures="none"),
    "qubes-mgmt-salt-base-topd": dict(
        test="clear the cache and `sync_all`, then `sudo qubesctl --dom0-only top.status` and `top.enabled`",
        lint=NO_LINT, reuse="`TopUtils` (`_utils/toputils.py`) and `PathUtils` (`_utils/pathutils.py`) for every path conversion",
        fixtures="none"),
    "qubes-mgmt-salt-dom0-qvm": dict(
        test="`tests/tests-salt-call`; `sudo qubesctl --dom0-only state.single qvm.prefs <test-vm> memory=500 test=True`",
        lint=NO_LINT, reuse="the existing `qvm.*` state modules and `qubes-mgmt-salt-base` helpers",
        fixtures="`tests/tests-salt-call` and `tests/init.sls`"),
    "qubes-mgmt-salt-dom0-update": dict(
        test="clear the cache and `sync_all`, then `sudo qubesctl --dom0-only pkg.list_upgrades`",
        lint="none in CI (`shellcheck -x -e SC1117 update/dnf-cleancache update/dnf-makecache update/dsa-6607-update` locally)",
        reuse="`_call_yum(args, ...)` (no shell) and `_sanitize_output(output)`; keep the upstream `yumpkg.py` code and the `# QUBES-DOM0` markers",
        fixtures="none"),
    "qubes-mgmt-salt-dom0-virtual-machines": dict(
        test="`sudo qubesctl --dom0-only state.sls qvm.<state> test=True`, then without `test=True`, in a scratch dom0",
        lint=NO_LINT, reuse="`qvm/template-gui.jinja` (`gui_common`) and the existing state files", fixtures="none (openQA covers install-time states)"),
    # qrexec-ipc
    "qubes-core-qrexec": dict(
        test="`xvfb-run ./run-tests` (`USE_ASAN=1` for ASan/UBSan); `env TERM=dumb ./run-vim-tests`; `make -C fuzz test`",
        lint="`black -l80 --check --diff qrexec`; `pylint qrexec` (shared `.lint`); C builds with `-Werror`",
        reuse="`sanitize_message_from_agent()`, `validate_request_id()`, `validate_service_name()`, `sanitize_name()` between `/* sanitize start */` and `/* sanitize end */`; `sanitize_domain_name()` and `sanitize_service_name()` in `qrexec/utils.py`; `read_all_up_to_limit()`; the wire structs and limits in `libqrexec/qrexec.h`",
        fixtures="`qrexec/tests/{policy,tools,socket}/` (unittest classes run by pytest); policy tests beside `qrexec/tests/policy/parser.py`"),
    "qubes-core-qubesdb": dict(
        test="`make all`; fuzz target `CC=clang CXX=clang++ LIB_FUZZING_ENGINE=-fsanitize=fuzzer make -C fuzz`",
        lint="none (C `-Werror`)",
        reuse="`verify_hdr()`, `verify_path()`, `verify_data()` in `daemon/db-cmds.c`; keep the `_WIN32` branches compiling",
        fixtures="the libFuzzer target in `fuzz/`"),
    "qubes-core-vchan-socket": dict(
        test="`./run-tests` (no working CI)", lint="none (C `-Werror`)",
        reuse="the existing vchan API", fixtures="`tests/test_vchan.py` (both server and client variants)"),
    "qubes-core-vchan-xen": dict(
        test="`make all && make -C test`; `test/node` and `test/node-select` for a manual run",
        lint="none (C `-Werror`)", reuse="the existing vchan API; keep the Windows build working", fixtures="`test/` programs"),
    "qubes-gui-common": dict(
        test="none here; build and run the consumers (qubes-gui-daemon, qubes-gui-agent-linux, the Windows GUI agent)",
        lint=NO_LINT, reuse="the existing protocol structs and constants; protocol changes are versioned", fixtures="none"),
    "qubes-linux-utils": dict(
        test="`python3 -m coverage run -m unittest discover -v imgconverter -p test.py`; `make -C qrexec-lib check NO_REBUILD_TABLE=1`; `gptfixer/test.sh`",
        lint="none (C `-Werror`)",
        reuse="libqubes-pure: `qubes_pure_validate_file_name_v2()`, `qubes_pure_validate_symbolic_link_v2()`, `qubes_pure_string_safe_for_display()`, `qubes_pure_is_valid_qube_name()`, `qubes_pure_parse_nonneg_ll()`; a changed public function gets a `_v2`/`_ext` sibling, the old one stays as a wrapper",
        fixtures="`qrexec-lib/validator-test.c`; `imgconverter/qubesimgconverter/test.py`; `gptfixer/test.sh`"),
    "qubes-notification-proxy": dict(
        test="`cargo test` (run in the RPM, Debian and Arch package builds)",
        lint="none (not rustfmt-clean; format only the lines you add)",
        reuse="`validate_guest_image()` and the other server-side checks in `src/lib.rs`",
        fixtures="the `#[cfg(test)]` module in `src/lib.rs`"),
    "qubes-rpm-oxide": dict(
        test="`cargo test --all-features --release` (run in the package builds)",
        lint="none in CI (rustfmt-clean)",
        reuse="`check_hash_algorithm(hash, AllowWeakHashes)` in `openpgp-parser/src/signature.rs` (the one crypto-policy gate)",
        fixtures="`#[cfg(test)]` modules, `rpm-writer/tests/`, the fixtures in `data/`"),
    # tools-misc
    "panic_report": dict(
        test="`python3 -m http.server -d src 8000`, then open the sample URL from `README.md` in a browser",
        lint=NO_LINT, reuse="`document.createTextNode()` for decoded text", fixtures="none"),
    "qubes-dummy-backlight": dict(
        test="none; `make module`",
        lint="none in CI (`clang-format --dry-run --Werror module/dummy_backlight.c`; `shellcheck -x -e SC1117 dom0/qubes.SetBrightness vm/qubes-set-backlight.sh vm/20-dummy-backlight.sh`)",
        reuse="the regex and range allow-list in `dom0/qubes.SetBrightness`", fixtures="none"),
    "qubes-dummy-psu": dict(
        test="`make test` (builds the module and client and loads the module; manual)",
        lint="none in CI (`clang-format --dry-run --Werror module/dummy_psu.c module/dummy_psu.h receiver/qubes-psu-client.c`; `shellcheck -x -e SC1117 receiver/20-dummy-psu.sh`)",
        reuse="the kernel helpers `strscpy()`, `copy_from_user()`, `kstrtoint()` and `pr_*` logging", fixtures="none"),
    "qubes-g2g-report": dict(
        test="`python3 -m py_compile g2g-report.py qubes_g2g_report/*.py qubes_g2g_report/enums/*.py`, then a report run",
        lint=NO_LINT, reuse="the existing report modules and enums", fixtures="none; a before/after screenshot for layout changes"),
    "qubes-remote-support": dict(
        test="none (CI targets R4.1/R4.2)",
        lint="none in CI (`bash -n` and `shellcheck -x -e SC1117 qubes-remote-support-receiver-*`; `python3 -m pylint remote_gui`)",
        reuse="the existing receiver scripts", fixtures="none"),
    "qubes-screenshot-helper": dict(
        test="none", lint="none in CI (`sh -n qvm-move-to-chosen-vm`; `shellcheck -x -e SC1117 qvm-move-to-chosen-vm`; `desktop-file-validate qubes-save-image-in-vm.desktop`)",
        reuse="n/a (one 14-line script)", fixtures="none"),
    "qubes-system76-firmware": dict(
        test="`cargo test` (upstream fork; the Qubes RPM packaging is on branch `main`)",
        lint="`cargo fmt --all -- --check`; `cargo clippy --all-targets`",
        reuse="upstream's code; Qubes-only changes stay in the packaging branch", fixtures="none"),
    "qubes-vhost-frontend": dict(
        test="no tests yet; `cargo check --all-targets`",
        lint="`cargo fmt --all -- --check`; `cargo clippy --all-targets -- -D warnings`",
        reuse="the rust-vmm crates it builds on; no new dependencies", fixtures="none"),
    "qubes-xscreensaver": dict(
        test="none (`%define build_tests 0`)",
        lint="none in CI (`sh -n xscreensaver-autostart`; `bash -n xscreensaver-newlogin-wrapper update-xscreensaver-hacks`; `shellcheck -x -e SC1117` on them)",
        reuse="the upstream spec constructs (kept so the spec compares easily with Fedora's); C patches in upstream's GNU style",
        fixtures="none"),
    "qubes-zfs-dkms": dict(
        test=qb("zfs-dkms"), lint=NO_LINT, reuse="the spec's existing source checksums", fixtures=NONE_FIX),
    "rust-vmm": dict(
        test="`cargo all-features test` (upstream fork; Qubes work is on branch `os-handle`)",
        lint="`cargo fmt --all -- --check --config format_code_in_doc_comments=true`; `cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks`",
        reuse="the upstream crates' validators; send upstream bugs to rust-vmm/rust-vmm",
        fixtures="upstream tests per crate"),
    "rust-vmm-xen": dict(
        test="`cargo test --workspace` (branch `virtio-pvh`)",
        lint="`cargo fmt --all -- --check`; `cargo clippy --workspace --all-targets -- -D warnings`; `RUSTDOCFLAGS=\"-D warnings\" cargo doc --workspace --no-deps`",
        reuse="the `xen-sys` bindings and the existing ioctl wrappers", fixtures="the bindgen layout tests in `xen-sys`"),
    "vhost": dict(
        test="`cargo all-features test` (upstream fork; Qubes work is on branch `xen-frontend`)",
        lint="`cargo fmt --all -- --check --config format_code_in_doc_comments=true`; `cargo all-features clippy --all-targets -- -D warnings -D clippy::undocumented_unsafe_blocks`",
        reuse="`VhostUserMsgValidator::is_valid()` for every wire message",
        fixtures="unit tests beside the code and `vhost-user-backend/tests/vhost-user-server.rs`"),
    "xen": dict(
        test="`make -C tools/tests/<suite> run`; Xen's own GitLab CI (the Qubes branch `dev-qubes` is the patch queue of qubes-vmm-xen)",
        lint="Xen `CODING_STYLE` and MISRA C (`docs/misra/rules.rst`); `./scripts/get_maintainer.pl -f <file>` for recipients",
        reuse="`copy_from_guest()`, `guest_handle_okay()` and the existing hypercall helpers; fixes go to xen-devel",
        fixtures="`tools/tests/` suites"),
    # windows
    "qubes-core-agent-windows": dict(
        test="`build.cmd Release` with the EWDK, then install QWT in a Windows qube",
        lint="MSVC `/W4 /WX` (`stdc17`) in the project files",
        reuse="qubes-windows-utils (`log.h`, `qubes-io.h`, `utf8-conv.h`, `exec.h`, `config.h`, `pipe-server.h`, `vchan-common.h`); `win_perror()` for errors",
        fixtures="none"),
    "qubes-gui-agent-windows": dict(
        test="`build.cmd Release` with the EWDK, then a Windows qube with the agent",
        lint="MSVC `/W4 /WX`",
        reuse="`VchanReceiveBuffer()`, `IS_RESOLUTION_VALID()`, `NUM_PAGES`; checks where input enters (`HandleKeypress()`)",
        fixtures="the helper programs in `test/` (`dump-windows`, `test-window`)"),
    "qubes-installer-qubes-os-windows-tools": dict(
        test="`build.cmd` with the EWDK, then install the ISO in a Windows qube",
        lint=NO_LINT, reuse="the WiX component groups in `vs2022/installer/*.wxs`", fixtures="none"),
    "qubes-pecheck": dict(
        test="`make check` with GCC and with Clang (branch `for-review`)",
        lint="the Makefile's `-Wall -Wextra -pedantic-errors`; Clang `-Weverything`",
        reuse="`untrusted_` names for parsed fields; `LOG(...)` and `LOG_SECTION(...)`; helpers return `false` on rejection",
        fixtures="the test data used by `make check`"),
    "qubes-vmm-xen-windows-pvdrivers": dict(
        test="the QWT build (`build.cmd`) and openQA", lint=NO_LINT,
        reuse="upstream's drivers; fixes go upstream first", fixtures="none"),
    "qubes-windows-tools-cross": dict(
        test="deprecated (R4.1/R4.2 placeholder)", lint=NO_LINT, reuse="n/a", fixtures="n/a"),
    "qubes-windows-utils": dict(
        test="`build.cmd Release` with the EWDK", lint="MSVC `/W4 /WX`",
        reuse="`StringCch*`/`StringCb*`/`PathCch*` with `MAX_PATH_LONG`; `MultiByteToWideChar(..., MB_ERR_INVALID_CHARS, ...)`",
        fixtures="none"),
    "qvm-create-windows-qube": dict(
        test="create a Windows qube end to end with the changed script",
        lint="`bash -c 'shopt -s globstar nullglob; shellcheck --external-sources --source-path=SCRIPTDIR **/*.sh'`",
        reuse="the existing helper functions in the scripts", fixtures="none"),
    # docs
    "qubes-doc": dict(
        test="`python -m pip install -r requirements.txt` then `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html` (any warning fails)",
        lint="`sphinx-lint` on the changed files (a local aid; `main` has findings)",
        reuse="glossary terms (`:term:`), cross-references (`:doc:`, `:ref:`, `:option:`), `.. note::` and `.. warning::` directives; link to the existing page instead of copying it",
        fixtures="n/a; reviewers read the Read the Docs preview"),
    "qubesos.github.io": dict(
        test="the website build (the shared `.website` CI job runs `_utils/gitlabci.sh` with Jekyll)",
        lint="none (the build runs hunspell)",
        reuse="the layouts in `_layouts/` and `_includes/`, data in `_data/`; documentation lives in qubes-doc",
        fixtures="n/a"),
    "qubes-posts": dict(
        test="the website build (the shared `.website` CI job)",
        lint=NO_LINT, reuse="the front matter and layout of existing posts", fixtures="n/a"),
    "qubes-secpack": dict(
        test="`git tag -v` and the detached signatures (no CI)",
        lint=NO_LINT, reuse="`QSBs/qsb-template.txt` (security team only)", fixtures="n/a"),
}

PKG_REUSE_SYSTEM = ("the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, "
                    "`# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder`")
PKG_REUSE_USERLAND = ("the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature "
                      "files in `.qubesbuilder`, and `git format-patch` patches in upstream style")
SYSTEM_DIST = {"qubes-dracut": ("host-fc37",), "qubes-grubby-dummy": ("vm-fc41",), "qubes-plymouth": ("host-fc37",),
               "qubes-sbsigntools": ("host-fc37",), "qubes-vmm-xen-stubdom-legacy": ("host-fc37",),
               "qubes-vmm-xen-guest": ("vm-bookworm",),
               "qubes-meta-packages": ("host-fc41", "vm-fc41", "vm-bookworm", "vm-archlinux"),
               "qubes-repo-templates": ("host-fc41", "vm-fc41", "vm-bookworm", "vm-archlinux")}
LEGACY_DNF = {"qubes-dnf", "qubes-libcomps", "qubes-libdnf", "qubes-librepo", "qubes-libsolv"}
SYSTEM_EXTRA = {
    "qubes-linux-kernel": dict(test_extra="; `./gen-config config-base config-qubes` for Kconfig changes",
                               reuse="`PatchN:` lines in `kernel.spec.in` (not `series.conf`), `##` comments in `config-qubes`, `gen-config`'s exact-match check"),
    "qubes-vmm-xen": dict(test_extra="; openQA (`openQArun`)",
                          reuse="`xen.spec.in` numbered patch bands, the `# BEGIN QUBES SPECIFIC PART` blocks and `%dnl` for commented macros"),
    "qubes-vmm-xen-stubdom-linux": dict(test_extra="; `make get-sources && make -f Makefile.stubdom`",
                                        reuse="the versions kept in step across `.qubesbuilder`, `Makefile.vars` and the spec; `err(1, ...)` in the C helpers"),
    "qubes-vmm-xen-unified": dict(test_extra="; needs a `pesign`-tagged runner", reuse="`25_unified_xen_linux` in POSIX sh, sourcing `grub-mkconfig_lib`"),
    "qubes-sbsigntools": dict(test_extra=" (its `%check` runs `make check`)", fixtures="`make check` in `%check`"),
    "qubes-meta-packages": dict(reuse="the marker-based `pacman.conf` helpers, `systemd-run ... || :` for RPM-database key operations in scriptlets, manifests for every distribution in step"),
    "qubes-repo-templates": dict(reuse="`repos/Makefile`, shared by the RPM, Debian and Arch builds"),
    "qubes-intel-microcode": dict(reuse="the `%post` scriptlet that rebuilds initramfs images; version bumps come with their checksums"),
}
USERLAND_DIST = {"qubes-openssh": ("host-fc37",), "qubes-python-u2flib-host": ("host-fc37",),
                 "qubes-xorg-x11-drv-amdgpu": ("host-fc37",), "qubes-xorg-x11-drv-intel": ("host-fc37",),
                 "qubes-python-fido2": ("vm-bookworm", "vm-trixie"), "qubes-python-looseversion": ("vm-bookworm", "vm-trixie"),
                 "qubes-python-xcffib": ("vm-buster",), "qubes-linux-gbulb": ("host-fc41", "vm-bookworm", "vm-trixie"),
                 "qubes-salt": ("host-fc41", "vm-fc44", "vm-trixie"), "qubes-xorg-x11-server": ("host-fc41", "vm-fc44"),
                 "qubes-python-qasync": ("host-fc41", "vm-trixie"), "qubes-python-objgraph": ("host-fc41", "vm-fc44"),
                 "qubes-python-panflute": ("host-fc41", "vm-fc44"), "qubes-linux-scrypt": ("host-fc41", "vm-fc44"),
                 "qubes-libwnck3": ("host-fc41", "vm-fc44"), "qubes-xfdesktop": ("host-fc41", "vm-fc44")}
USERLAND_RETIRED = {"qubes-python-daemon", "qubes-python-lockfile", "qubes-python-quamash"}
USERLAND_EMPTY_BUILDER = {"qubes-python-cffi", "qubes-python-hid"}


def fill_packaging(name, family):
    comp = name[len("qubes-"):] if name.startswith("qubes-") else name
    if family == "packaging-system":
        extra = SYSTEM_EXTRA.get(name, {})
        if name in LEGACY_DNF:
            return dict(test="the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder`",
                        lint=NO_LINT, reuse="the shared legacy Debian DNF stack layout (family guide)",
                        fixtures="upstream tests run by `debian/rules`")
        if name == "qubes-grubby-dummy":
            return dict(test=qb(comp, "vm-fc41") + " (no CI in the repository)", lint=NO_LINT,
                        reuse=PKG_REUSE_SYSTEM, fixtures=NONE_FIX)
        dists = SYSTEM_DIST.get(name, ("host-fc41",))
        return dict(test=qb(comp, *dists) + extra.get("test_extra", ""), lint=NO_LINT,
                    reuse=extra.get("reuse", PKG_REUSE_SYSTEM), fixtures=extra.get("fixtures", NONE_FIX))
    if name in USERLAND_RETIRED:
        return dict(test="retired (Travis-only, R4.0/R4.1 era)", lint=NO_LINT, reuse="n/a", fixtures="n/a")
    if name in USERLAND_EMPTY_BUILDER:
        return dict(test="none: `.qubesbuilder` is `{}`, so builderv2 builds nothing", lint=NO_LINT,
                    reuse=PKG_REUSE_USERLAND, fixtures="upstream tests in `debian-pkg/debian/rules`")
    dists = USERLAND_DIST.get(name, ("host-fc41",))
    return dict(test=qb(comp, *dists), lint=NO_LINT, reuse=PKG_REUSE_USERLAND, fixtures=NONE_FIX)
