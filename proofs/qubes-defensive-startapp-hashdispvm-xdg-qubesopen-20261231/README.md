# Defensive fixes for the app launcher helpers in the Linux agent

This directory has 4 fix patches and 3 test patches for three small bugs in the helpers that launch applications and open files inside a qube. Nothing here has been sent upstream.

None of the bugs breaks a Qubes OS isolation boundary. The helpers run inside one qube, for the user who started them. So these are tracker-only fixes, not security advisories.

## What each patch fixes

| Patch | What breaks | Fix |
|---|---|---|
| 1 | `qubes.StartApp` compares the `bytes` that QubesDB returns with a `str`, so the `/hash-app-dispvm/` entry never matches. An app with a long name is never forced into a disposable, even with the feature enabled | Compare with the encoded app name |
| 2 | dom0 writes the legacy entry as 0 when the feature is off. Any value counted as on, so disabling it for an app with a short name did nothing | Accept only the value 1 |
| 3 | An app with `DBusActivatable=true` and a drop-in in `/etc/qubes/applications/` fails with a `TypeError`, because a launcher made from a key file has no id | Take the service name from the desktop file name |
| 4 | `qubes-open` gives its argument to `pidwait` as a regular expression. A URL with `?`, `(`, `[` or a leading `-` does not match, so the script returns while the viewer is open and the disposable is destroyed | Escape the expression and pass `--` |
| 5 to 7 | Tests for patches 1 to 4 | |

Patch 2 changes behaviour for one case. Before, a disabled legacy entry forced a disposable. Now it does not.

## What is left alone

- The `qubes-open` patch touches only the `pidwait` call. The refusal of desktop entry files, which is a separate change, is not part of this bundle.
- The same audit found three more bugs, in `qubes.GetImageRGBA`, in the split-ssh package and in `qopen-in-vm.c`. Earlier bundles already patch them.
- `qubes.StartApp` keeps the rest of its logic, including the 37 character limit of the legacy entry.

## Limits of the checks

- **Stand-ins.** The tests run the real scripts and modules. A fake QubesDB that returns `bytes` replaces the daemon, and a fake session bus replaces D-Bus. A stand-in `xdg-open` starts a background viewer, as `exo-open` does.
- **No Qubes OS run.** Nothing ran in a Qubes OS installation, with a real DisposableVM or with a real desktop environment.
- **Packaging.** The two new test files are listed in the RPM spec file. The tests need `pidwait` and `dbus-python`, and skip themselves when one is missing.
- **Timing.** The `qubes-open` tests use a viewer that runs for one second. They check that the script returned after the viewer finished, not how long it took.

## How it was checked

`verify.sh` clones the repository and applies the patches to the recorded base commit. It compares the tree with `trees.json` and reverts the patches to prove that the base tree comes back.

Then it applies only the test patches to a second clone of the base commit. Exactly the tests in `harnesses/expected-base-failures.txt` must fail there. On the patched tree all 13 tests must pass.

The output is in `verification.log`. The file `style-check.log` holds the mechanical checks of the commit messages and of this page.

```
QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the bugs | Gemini 4 Neon |
| Patches, tests, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the patches and of this page | Gemini 4 Carbon |

Gemini 4 Carbon writes none of the patches or text.

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote and checked the patches, and Gemini 4 Carbon reviewed them, without hand checks.
