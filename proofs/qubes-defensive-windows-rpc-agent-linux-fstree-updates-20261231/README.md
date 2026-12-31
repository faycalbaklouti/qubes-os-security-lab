# Qubes Windows agent and Linux agent: 8 defensive fixes, 11 patches, 1 held back

The Windows agent hands URLs and arguments from other qubes to the shell, and it starts commands as SYSTEM for any local user. The Linux agent has three smaller bugs, in the dom0 update check, in the file copy tree check and in a dnf plugin. This folder has 11 patches (8 fixes and 3 test commits) and the harnesses that fail on the base commits and pass with the patches. Nothing is sent upstream.

None of this is a Qubes security bulletin. Qubes Windows Tools is outside the bulletin scope, and `qubes.VMExec` is a full control service that `90-default.policy` denies between AppVMs. The Windows items bring the services closer to their Linux counterparts. A policy that allows only some arguments of `qubes.VMExec` or an `OpenURL` call from a source qube should limit what runs in the Windows qube, and today it does not.

No Windows qube was built or run for this work. The harnesses run the real source files on Linux against a small model of Windows, and PowerShell 7 runs the real `.ps1` files. They do not show that the agents build, link or work on Windows.

| Patch | Where | What breaks | Status | Tag held |
|---|---|---|---|---|
| windows 0001 | `open-url.c` | `qubes.OpenURL` passes the request to `ShellExecuteA()` as it is, so a drive path, a UNC path or a `file:` URL starts a program. The buffer also has no NUL byte | ready | `bug:low` |
| windows 0002 | `VMExec-Decode.ps1` | A `-` outside an escape is not rejected, and escaped bytes above 0x7F become `?` | ready | `bug:low` |
| windows 0003 | `VMExec.ps1` | The arguments are joined and given to `cmd.exe /c`, so `&` or `\|` in an argument starts more commands and a space splits an argument | ready | `bug:low` |
| windows 0004 | `qrexec-wrapper.c` | A command for a user who is not logged on runs as SYSTEM instead of failing | ready | `bug:low` |
| windows 0005 | `qrexec-agent.c` | The `qrexec_trigger` pipe is open to Everyone, and a request with the user `(null)` runs a local command as SYSTEM | held | `bug:low` |
| linux 0001 | `dnf-plugin-downloadurl.py` | `urllib` is not imported, so the url action with `--all-mirrors` and `--urlprotocols` raises a `NameError` | ready | `bug:low` |
| linux 0002 | `qubes-download-dom0-updates.sh` | In check-only mode every dnf error except code 1 prints `No new updates available` and exits with 0 | ready | `bug:low` |
| linux 0003 | `qubes-fs-tree-check.c` | A symlink with an unsafe name and a safe target counts as safe, and `--allow-all-names` is ignored for the target | ready | `bug:low` |
| linux 0004 to 0006 | `qubesagent/` | Tests for linux 0001 to 0003, each in its own commit | ready | none |

The tags are proposals. No separate priority judge has rated them.

Patch windows 0005 is held back until it runs on a live Windows qube. The agent cannot learn who a client is, because the pipe server in `qubes-windows-utils` gives it no client token and no process id. That library is not touched here. So the patch allows only SYSTEM and administrators on the pipe. A standard user can no longer call `qrexec-client-vm.exe`, and neither can an administrator whose process has a filtered token under UAC. The `qubes.SuspendPostAll` service runs `update-time.bat` as the qube's user. That script calls the same client, so the time update after a resume may stop working. The security descriptor string compiled but never ran. A client token check in the pipe server would be the proper fix, and it keeps standard users working.

The other limits:

- The `qubes.VMExec` service starts Windows PowerShell 5.1. The harness runs PowerShell 7.4 on Linux, which quotes arguments for programs in its own way.
- The new `VMExec.ps1` starts only applications that `Get-Command` finds, not cmdlets or aliases. A batch file still goes through the Windows shell, which parses its arguments.
- The URL check accepts the same lower case schemes as the Linux service, so `HTTP://` is refused.
- The Linux tests need `./run-tests` to build the tree check first. They skip themselves when the binary or the script is missing.
- Other bundles already cover the Windows utility library, the file receiver, the autologon tool, the empty rpc-config and autostart hunks of the agent, and the template repository query. These files are untouched.

The `update-time.bat` script gives `qrexec-client-vm.exe` three arguments where the source reads four. I only read this and did not run it, and no patch changes it.

## Check it

The script `verify.sh` applies each patch to a fresh clone and compares the tree with `trees.json`. It runs every harness on the base tree, where it must fail, and on the patched tree, where it must pass. It also compiles the three changed C files with MinGW and runs the whole Linux unit test suite. Set `QUBES_REPOS_DIR` to a directory with clones of the two agent repositories and of four helper repositories, which the script lists in its header. PowerShell must be installed. MinGW and `shellcheck` are used when present.

```
QUBES_REPOS_DIR=/path/to/clones PWSH=/path/to/pwsh ./verify.sh
```

`verification.log` is a full run. The decisive lines:

```
-- open-url, base tree (must fail)
FAIL drive path: expected refuse, got run
FAIL UNC path: expected refuse, got run
-- vmexec, base tree (must fail)
FAIL '&&' inside an argument ran a second command
-- qrexec-wrapper, base tree (must fail)
FAIL user not logged on, not piped: status 0, started as SYSTEM 1 time(s), expected status not 0 and 0
-- test_package_managers.TestDownloadDom0Updates, base tree (must fail)
AssertionError: 0 != 127
-- test_package_managers.TestDnfPluginDownloadUrl, base tree (must fail)
NameError: name 'urllib' is not defined. Did you forget to import 'urllib'
RESULT: all checks passed
```

## Files

| Path | Content |
|---|---|
| `patches/` | One folder per repository with the patches in apply order |
| `trees.json` | Base commits, and the commit and tree after each patch |
| `harnesses/` | `open-url` and `qrexec-wrapper` (C against a model of Win32), `vmexec` (PowerShell against the Linux decoder) |
| `verify.sh`, `verification.log`, `style-check.log` | The check, one run of it, and the text checks of this page and of every commit message |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Review of the patches, the harnesses and this page | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote the patches, the tests, the harnesses and this page, and Gemini 4 Carbon reviewed them, and nothing was checked by hand. Every patch applies to the base commits, and `verification.log` shows the harness runs.
