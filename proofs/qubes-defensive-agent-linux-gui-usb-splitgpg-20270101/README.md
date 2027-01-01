# Seven small fixes for the GUI daemon, desktop widgets, Qube Manager and appmenus

These are seven reliability fixes in four Qubes OS repositories, in thirteen commits. Six fixes come with a test in a separate commit. The wrong dialog title in Qube Manager has none. None of the fixes is presented as a security fix. The patch series are in `patches/`, and `verify.sh` rebuilds and checks every tree.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-gui-daemon` | `74767b65a5d279487e5bbfd241035509a901f349` | `bcffbb75d8d307e78cda42b70099110f2dcaf725` | `c8a726a20e01de8660e7ac3159239cce1aaa84fe` |
| `QubesOS/qubes-desktop-linux-common` | `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` | `72447969ddbf42b979872ec8181307a693c0c586` | `659e858ee223049bad9a89d16cbf1837e8c3317f` |
| `QubesOS/qubes-desktop-linux-manager` | `29328b587ebcd80ad524d02ff3253600e35747ee` | `7a97e0afa30acc50661fe0ef99d96f9ddcb6a328` | `4220ffee810965a1b32f3499c71a743e6d7b5b8d` |
| `QubesOS/qubes-manager` | `a12e503d527ddbf4d9214bf6b39f5b1d9ec801d9` | `01e5fa1d3d7eed5f0fbddc77a6d3fcc2edd55a95` | `8d55b2b08e873ca4ff668b4fa4c88b5580b750ea` |

## What each fix changes

**qubes-desktop-linux-manager**

- The tray menu offers "Force shutdown" after a shutdown fails because other qubes use the qube. Cancel and Escape ran the forced shutdown as well, so backing out of the dialog shut down a NetVM or USB qube under its clients. Only OK does it now.

**qubes-manager**

- One `os-eol` feature that is not a date made `VmInfo.update_power_state()` raise on every refresh, so Qube Manager could not start. `qvm-features` accepts any value. A malformed value is now ignored.
- A qube that disappears before Qube Manager lists it, such as a short-lived disposable, made its `domain-delete` event raise `StopIteration`. The event is now ignored for an unlisted qube.
- A failed shutdown was reported as "Error starting Qube!". It now uses the shutdown title. This commit has no test, because the change is a text.

**qubes-desktop-linux-common**

- Unsetting the `menu-items` feature did not refresh the qube's menu, although setting it did. The set handler now also handles the delete event.

**qubes-gui-daemon**

- `qubes-localgroup.sh` used `>& /dev/null`, which dash rejects with "Bad fd number". On Debian, `/bin/sh` is dash, so `xhost` never ran and a shell that sourced the script stopped. It now redirects with `>/dev/null 2>&1`.
- `watch-screen-layout-changes` ignores SIGCHLD and blocks SIGTERM for its own use, and both settings survive `exec()`. Every layout handler therefore ran with SIGTERM blocked and with SIGCHLD set to SIG_IGN. A handler written in C or Python, such as `qvm-start-gui`, then cannot wait for its children. Waiting fails with `ECHILD`, and the exit statuses are lost. Shell handlers are not affected, because dash and bash install their own SIGCHLD handler. The child now restores both signals before the exec.

## How it was checked

| Evidence | What ran | What it shows |
|---|---|---|
| Three arms per fix | Each of the six tested fixes has a test that fails on the base, passes with the fix, and fails again with the fix reverted, for the reason the test names | The tests exercise the changed lines |
| Normal use | Existing or unchanged-behaviour tests in every repository, for example the force shutdown that the user confirms and an `os-eol` date in the past and in the future | They pass on the base and on the patched tree |
| Suites | The Qube Manager and tray test files, and the GUI daemon tests, pass on the patched tree | No other test of those files broke |
| Lint | `shellcheck` and `bash -n` on the changed shell script, `-Wall -Wextra -Werror` on the changed C file, `py_compile` on the changed Python files | No new findings |

Everything ran on plain Linux with Python 3.12.3, bash 5.2 and dash 0.5.12. The GTK and Qt tests run under a private Xvfb. The tests replace `xhost`, the qrexec tools and the appmenu subprocesses with stand-ins, so nothing is shut down, sent or installed. Each commit has the author and committer `faycalbaklouti`, equal dates, no trailers, and `git diff --check` reports nothing.

To check it yourself, put clones of the four repositories and of three dependencies in one directory. The dependencies are the admin daemon, its client library and qrexec. Then run this:

```sh
REPOS_DIR=<directory> bash verify.sh
```

The script uses `../work/venv/bin/python` if that exists and `python3` otherwise. Set `PYTHON` to another interpreter if you need one. It needs the modules named at the top of `verify.sh`. Set `RCC` if the Qt resource compiler is neither in `/usr/lib/qt6/libexec` nor in the PySide6 package of that interpreter. The script exits 2 on a setup error and otherwise ends with `ALL CHECKS PASSED`. `verification.log` is the log of the run behind these results.

## What was not tested

- Nothing ran on Qubes OS. No qube was shut down from the tray, no GuiVM started, and no Debian session sourced `qubes-localgroup.sh`.
- The layout handler test changes the screen size of a private Xvfb and reads the signal state of the handler. It does not run `qubes-guid`.
- Without a `qubes-linux-utils` clone, `verify.sh` runs only the three appmenus tests that this change and its neighbours need, because the rest of that suite draws icons. With the clone it runs the whole suite.
- We claim no security impact for any of these fixes.

## Left out

The audit reported twelve items, most of them lists of several defects. Here is what was dropped and why.

- The `qubes-gui-agent-linux` items need a change to C code that has no test harness in the repository: the clipboard wipe timer, the virtual input key release and the tray icon bookkeeping. Without a test that can fail, we did not send them.
- Two claims did not hold. Resuming a qube in Qube Manager already starts it, and `XFreeModifiermap` accepts a null pointer.
- The firewall and DNS handling behind systemd-resolved, the staging of dom0 updates, the icon receiver cache, the DisposableVM editor and the appmenu precedence rules are either larger changes or overlap earlier work.
- The Global Config and Qubes Manager widget work on worker threads and model rows needs a design decision first.

<details><summary>Commits</summary>

`QubesOS/qubes-gui-daemon`

- `a1672e29675e4791a1ef01a0d871c0d1b7ada15f` gui-daemon: use POSIX redirection in qubes-localgroup.sh
- `4f69f3386542937d8237090e454e8378aa450146` gui-daemon: test qubes-localgroup.sh under dash
- `de8f805b116ab3594ab14afb65bdfa5e5b722cd5` watch-screen-layout-changes: reset signals for the handler
- `bcffbb75d8d307e78cda42b70099110f2dcaf725` gui-daemon: test the signal state of the layout handler

`QubesOS/qubes-desktop-linux-common`

- `0502ef2537681bf51ac020f925530578963ed553` appmenus: update the menu when menu-items is unset
- `72447969ddbf42b979872ec8181307a693c0c586` tests: update the menu on a menu-items change

`QubesOS/qubes-desktop-linux-manager`

- `e6a683da97ca7a8e5f91681bbc44a39a25c3f123` Don't force shut down a qube when the dialog is cancelled
- `7a97e0afa30acc50661fe0ef99d96f9ddcb6a328` Test that cancelling the force shutdown dialog does nothing

`QubesOS/qubes-manager`

- `a719a2599408b04c9e40a365a57939d43dfb39ec` qube_manager: don't crash on a malformed os-eol feature
- `58802565601d3e80312e8ec276f195730c65c995` tests: cover the os-eol feature in VmInfo
- `b91b8814f1fe6a7d430a5199e769e573fed7f0df` qube_manager: fix the title of the shutdown error
- `c4ce566d88fd94bafdae942258c1956736d535d2` qube_manager: ignore removing a qube that is not listed
- `01e5fa1d3d7eed5f0fbddc77a6d3fcc2edd55a95` tests: domain-delete of a qube that was never listed

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Carbon |
| Patches, tests, harness and this text | Claude Sonnet 5.5 and Claude Sonnet 5.6 |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, and Claude Sonnet 5.5 and 5.6 wrote the patches, tests, and this text, with no step checked by hand.
