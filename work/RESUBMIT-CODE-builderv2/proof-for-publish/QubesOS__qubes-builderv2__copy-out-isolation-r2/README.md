# qubes-builderv2: copy out only the requested path

Proof for the revised [QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274). With the Qubes executor, the builder copies one path out of a disposable, but the disposable can send more top-level entries, and the builder writes all of them into the destination directory. For the fetch stage, that directory holds the sources of all components. So a compromised fetch disposable of one component can plant a git hook in another component. The hook then runs during the next verified fetch of that component. The change unpacks into an empty directory and keeps the transfer only if it holds exactly the requested entry.

| | |
|---|---|
| Base | `main` `12fc331b832e7384ceeba902a2af6978464857cc` |
| Change | commit `96b935628feacd8eafaea53c746802760a5e46ba`, tree `e3435757cf79e68340a39cc7dfcee6dab0c663b4`: [`0001-qubes-copy-out-only-the-requested-path.patch`](0001-qubes-copy-out-only-the-requested-path.patch) |
| System | Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`, `xen-4.19.6-7.fc41`), installed in a KVM virtual machine |
| Builder | builder qube `work-qubesos` and disposable template `qubes-builder-dvm`, set up as the builder's README describes, Fedora 44 (`qubes-utils-4.3.19-1.fc44`, `git-core-2.56.1-1.fc44`, `python3-3.14.10-2.fc44`, `python3-pytest-8.4.2-2.fc44`) |
| KSM | on in the KVM host; nothing here measures timing or memory |

Every run used real disposables, real qrexec and the real `qfile-unpacker`. Nothing is mocked. A compromised disposable is emulated by code in that disposable that replaces its copy-out service, which an attacker with root there can do.

## The fetch scenario

1. A real `qb package fetch` of `app-linux-img-converter` (its signed tag is verified in a disposable).
2. The fetch disposable of another component, `evil-comp`, is compromised: its copy-out service also sends `app-linux-img-converter/.git/hooks/reference-transaction`. The copy-out runs exactly as the fetch plugin does it (`/builder/evil-comp` into `artifacts/sources`).
3. A second real `qb package fetch` of `app-linux-img-converter`.

| Tree | Step 2 | After step 3 |
|---|---|---|
| stock `main` | completed without error, the hook is in `app-linux-img-converter` | `git status: M qvm-convert-img`, the file ends with the hook's line |
| with the change | `ExecutorError: Failed to copy-out: expected only 'evil-comp'` | source clean |
| with the change, `qubes.py` reverted | completed without error | modified, as on stock |

The run with the change used commit `c6ac5c3d`. Its `qubes.py` is the same file as in the final commit (git blob `cc7c4fd3`), which only adds the second test below. Log: [`logs/e2e.log`](logs/e2e.log). Each `qb` run is in full under [`logs/full/`](logs/full/). Scripts: [`harness/g-e2e.sh`](harness/g-e2e.sh), [`harness/step2.py`](harness/step2.py), [`harness/builder.yml`](harness/builder.yml).

## The new test

`test_qubes_copy_out_extra_entry` in `tests/test_executors.py` runs a real disposable whose copy-out service also sends a new file inside a sibling directory that already exists in the destination. The second test, `test_qubes_copy_out_unwritable_destination`, copies out into a directory the builder can't write. The copy-out must fail with `ExecutorError`, because that is the error after which the executor cleans up the disposable.

`./run-tests.sh tests/test_executors.py -k 'test_qubes_copy_out_extra_entry or test_qubes_copy_out_unwritable_destination'`:

| Tree | extra entry | unwritable destination |
|---|---|---|
| `main` plus the tests (that is, the change with `qubes.py` reverted) | FAILED: `DID NOT RAISE <class 'qubesbuilder.executors.ExecutorError'>` | PASSED |
| with the change | PASSED | PASSED |
| with the change minus its `except OSError` branch | PASSED | FAILED: `PermissionError`, disposable left running |

Log: [`logs/unit-arms.log`](logs/unit-arms.log), full pytest output under [`logs/full/`](logs/full/).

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

No staging directory was left behind in any case. The run with the change used commit `c6ac5c3d`, with the same `qubes.py` as the final commit. Logs: [`logs/regress-stock.log`](logs/regress-stock.log) and [`logs/regress-with-change.log`](logs/regress-with-change.log). The stock log ends with a shell error from the driver script. The script was changed while that run was finishing, after every case had run.

## Build and CI checks

A component build through the Qubes executor, the way CI's component jobs run it: `./qb -c app-linux-img-converter -d vm-fc44 package fetch init-cache prep build`.

| Tree | Result |
|---|---|
| stock `main` | exit 0, `qubes-img-converter-1.2.19-1.fc44.noarch.rpm` and `.src.rpm` built |
| with the change | exit 0, same packages, no staging directory left |

Logs: [`logs/build-stock.log`](logs/build-stock.log) and [`logs/build-with-change.log`](logs/build-with-change.log), with the full `qb` output of the second in [`logs/full/`](logs/full/). Two earlier attempts with the change are in [`logs/attempts/`](logs/attempts/). Both built the outputs of their stages and then stopped at a qrexec timeout. The call that timed out was the executor's state query from the builder qube to dom0, which `copy_out()` doesn't use. This lab dom0 has no desktop session, so `qubes.Notifications` calls from qubes left their qrexec connections hanging. The two runs above ran with those calls denied by a lab-only qrexec policy (`qubes.Notifications * @anyvm @default deny`).

CI's `pytest` job targets (`./run-tests.sh tests/test_executors.py tests/test_functions.py tests/test_objects.py tests/test_scripts.py tests/test_log.py tests/test_plugins.py tests/test_self_upgrade.py`), with docker and network available in the builder qube:

| Tree | Result |
|---|---|
| `main` plus the tests | 200 passed, 1 failed: `test_qubes_copy_out_extra_entry` (`DID NOT RAISE`) |
| with the change | 201 passed |

Logs: [`logs/ci-pytest.log`](logs/ci-pytest.log), full output in [`logs/full/ci-basetest3.log`](logs/full/ci-basetest3.log) and [`logs/full/ci-fixed3.log`](logs/full/ci-fixed3.log).

CI's lint jobs ran on both trees in a Fedora 40 container, as `.gitlab-ci.yml` runs them. Black 26.12.0 leaves all files unchanged. Mypy 1.15.0 prints the same single error on both trees, in `qubesbuilder/component.py:64`. Shellcheck 0.10.0 prints nothing. Log: [`logs/lint.log`](logs/lint.log), script [`harness/lint-in.sh`](harness/lint-in.sh).

## Not tested

A Windows disposable. `WindowsQubesExecutor` inherits the same `copy_out()`. The Windows sender sends each directory with mode 0755 and names the top-level entry after the requested path.

## How the lab was set up

- [`harness/dom0-setup.sh`](harness/dom0-setup.sh): the builder qube, the disposable template and the qrexec policy, as the builder's README describes.
- [`harness/tpl-setup.sh`](harness/tpl-setup.sh): the builder's dependency lists, installed in the template.
- [`harness/dvm-setup.sh`](harness/dvm-setup.sh): the `/builder` bind directory in the disposable template.
- [`harness/arms.sh`](harness/arms.sh): runs one part (`unit`, `e2e`, `regress`, `build` or `ci`) from dom0 on the given trees.
- `ethtool -K eth0 sg off` in sys-net: without it, forwarded HTTPS from qubes behind sys-firewall hangs in this KVM lab, so every run that needs the network ran after it.
