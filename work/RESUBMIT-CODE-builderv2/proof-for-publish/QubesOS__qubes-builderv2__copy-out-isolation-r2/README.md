# qubes-builderv2: copy out only the requested path

Proof for the revised [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274). With the Qubes executor, a disposable that the builder copies a path out of can send other top-level entries along with it, and the builder writes them into the destination directory. For the fetch stage that directory holds the sources of all components, so a compromised fetch disposable of one component can plant a git hook in another component, which then runs during that component's next verified fetch. The change unpacks into an empty directory and keeps the transfer only if it holds exactly the requested entry.

| | |
|---|---|
| Base | `main` `12fc331b832e7384ceeba902a2af6978464857cc` |
| Change | commit `c6ac5c3d6cb63db44fb82b8700998d86212c7afa`, tree `edddf8b4df676c4dbd860e77dda0b9a22f1616aa`: [`0001-qubes-copy-out-only-the-requested-path.patch`](0001-qubes-copy-out-only-the-requested-path.patch) |
| System | Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `xen-4.19.6-7.fc41`), installed in a KVM virtual machine |
| Builder | builder qube `work-qubesos` and disposable template `qubes-builder-dvm`, set up as the builder's README describes, Fedora 44 (`qubes-utils-4.3.19-1.fc44`, `git-core-2.56.1-1.fc44`, `python3-3.14.10-2.fc44`, `python3-pytest-8.4.2-2.fc44`) |
| KSM | on in the KVM host; nothing here measures timing or memory |

Every run used real disposables, real qrexec and the real `qfile-unpacker`; nothing is mocked. A compromised disposable is emulated by code in that disposable that replaces its copy-out service, which an attacker with root there can do.

## The fetch scenario

1. A real `qb package fetch` of `app-linux-img-converter` (its signed tag is verified in a disposable).
2. The fetch disposable of another component, `evil-comp`, is compromised: its copy-out service also sends `app-linux-img-converter/.git/hooks/reference-transaction`. The copy-out runs exactly as the fetch plugin does it (`/builder/evil-comp` into `artifacts/sources`).
3. A second real `qb package fetch` of `app-linux-img-converter`.

| Tree | Step 2 | After step 3 |
|---|---|---|
| stock `main` | completed without error, the hook is in `app-linux-img-converter` | `git status: M qvm-convert-img`, the file ends with the hook's line |
| with the change | `ExecutorError: Failed to copy-out: expected only 'evil-comp'` | source clean |
| with the change, `qubes.py` reverted | completed without error | modified, as on stock |

Log: [`logs/e2e.log`](logs/e2e.log). Scripts: [`harness/g-e2e.sh`](harness/g-e2e.sh), [`harness/step2.py`](harness/step2.py), [`harness/builder.yml`](harness/builder.yml).

## The new test

`test_qubes_copy_out_extra_entry` in `tests/test_executors.py` runs a real disposable whose copy-out service also sends a new file inside a sibling directory that already exists in the destination.

| Tree | `./run-tests.sh tests/test_executors.py -k test_qubes_copy_out_extra_entry` |
|---|---|
| `main` plus the test | FAILED: `DID NOT RAISE <class 'qubesbuilder.executors.ExecutorError'>` |
| with the change | PASSED |
| with the change, `qubes.py` reverted | FAILED: `DID NOT RAISE` |

Log: [`logs/unit-arms.log`](logs/unit-arms.log).

## Normal copy-outs and error cases

[`harness/regress.py`](harness/regress.py) drives `LinuxQubesExecutor.run()` through the copy-out shapes the plugins use and a few error cases.

| Case | stock `main` | with the change |
|---|---|---|
| file over an older copy, missing `-debuginfo` file skipped by pattern, directory with an internal symlink over an older one, sibling directory untouched | as expected | same |
| `dig_holes` on 8 MiB of zeroes | 4096 bytes allocated | same |
| failed copy-out over an older copy | `ExecutorError`, older copy removed | same |
| source path is a symlink with another name | arrives under the target's name | `ExecutorError`, nothing moved |
| destination not writable | `ExecutorError`, disposable removed | `ExecutorError`, disposable removed |
| directory sent with mode 0555, twice | first works; second fails with `PermissionError`, disposable left running | both `ExecutorError`, disposable removed |

No staging directory was left behind in any case. Logs: [`logs/regress.log`](logs/regress.log).

## Build and CI checks

RESULTS-BUILD-AND-CI

CI's lint jobs, run on both trees in a Fedora 40 container as `.gitlab-ci.yml` does: black 26.12.0 leaves all files unchanged, mypy 1.15.0 prints the same single error on both (`qubesbuilder/component.py:64`), shellcheck 0.10.0 prints nothing. Log: [`logs/lint.log`](logs/lint.log), script [`harness/lint-in.sh`](harness/lint-in.sh).

## Not tested

A Windows disposable. `WindowsQubesExecutor` inherits the same `copy_out()`; the Windows sender sends each directory with mode 0755 and names the top-level entry after the requested path.

## How the lab was set up

[`harness/dom0-setup.sh`](harness/dom0-setup.sh) creates the builder qube, the disposable template and the qrexec policy from the builder's README; [`harness/tpl-setup.sh`](harness/tpl-setup.sh) installs the builder's dependency lists in the template; [`harness/dvm-setup.sh`](harness/dvm-setup.sh) adds the `/builder` bind directory. [`harness/arms.sh`](harness/arms.sh) runs one part (`unit`, `e2e`, `regress`, `build`, `ci`) from dom0 on the trees given.
