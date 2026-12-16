# qubes-vm-update --no-progress --show-output loses or doubles a failed update's error output

A failed qube update, run with the no-progress and show-output options, prints the standard output of the qube twice and drops its error output. So the message that says why the update failed never appears. This happens with the 4.3.26 package of Qubes OS 4.3.2, and the command is `qubes-vm-update --no-progress --show-output`. On the main branch, every line from both streams appears under both prefixes. Without `--no-progress`, both versions print each line once.

Status: confirmed in two runs on Qubes OS 4.3.2, `bug:low`. It isn't a security issue, because it only changes how dom0 shows the output of a qube about its own update. It stays in this tracker, because we send only security fixes upstream for now. The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.

## Result

| Run | 4.3.26 | `main` |
|---|---|---|
| Stand-in agent prints one stdout and one stderr line and exits 24 | the stdout line under `:out:` and again under `:err:`, the stderr line missing | both lines under `:out:`, then both again under `:err:` |
| Real agent fails because the qube has no network, exit 23 | "Refreshing package info" twice, "Failed to download metadata" missing | every line twice, the error lines also under `:out:` |
| The same failures without `--no-progress` | each line once, the error shown | each line once, the error shown |

The first run, on a bare-metal machine with KSM off, showed the same pattern with its own stand-in (`first-run/error_exit_noprog_show__*.stdout`).

The output pasted in [QubesOS/qubes-issues#9449][i9449] shows it on R4.2.2 with qubes-vmupdate 4.2.28. After a failed run with these two options, the block of `cfm-d12:err:` lines there repeats the `cfm-d12:out:` block line for line. That issue reports a different error and doesn't mention this.

<details><summary>Stand-in agent with --no-progress --show-output, exit code 24 (captures/fail_noprog_show_pipes__*.stdout)</summary>

```text
# 4.3.26
test-standalone-sa:out: TEST_FAIL_STDOUT: package manager said something
test-standalone-sa:out: 
test-standalone-sa:err: TEST_FAIL_STDOUT: package manager said something
test-standalone-sa:err: 

# main
test-standalone-sa:out: TEST_FAIL_STDOUT: package manager said something
test-standalone-sa:out: TEST_FAIL_STDERR: Error: cannot download repomd.xml
test-standalone-sa:out: 
test-standalone-sa:err: TEST_FAIL_STDOUT: package manager said something
test-standalone-sa:err: TEST_FAIL_STDERR: Error: cannot download repomd.xml
test-standalone-sa:err: 
```

</details>

<details><summary>Stand-in agent with --show-output only, exit code 24 (captures/fail_show_pipes__*.stdout, the same on both branches)</summary>

```text
test-standalone-sa:out: TEST_FAIL_STDOUT: package manager said something
test-standalone-sa:err: TEST_FAIL_STDERR: Error: cannot download repomd.xml
test-standalone-sa:out: 
test-standalone-sa:err: 
```

</details>

<details><summary>Real agent on 4.3.26 with --no-progress --show-output, exit code 23 (captures/real_noprog_show_pipes__stock.stdout)</summary>

```text
test-standalone-sa:out: Refreshing package info
test-standalone-sa:out: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
test-standalone-sa:out: 
test-standalone-sa:err: Refreshing package info
test-standalone-sa:err: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
test-standalone-sa:err: 
```

With `--show-output` alone, the same failure prints the dnf errors, including two `Failed to download metadata` lines (`captures/real_show_pipes__stock.stdout`).

</details>

## Cause

The function `_run_command_and_wait_for_output()` handles a failed command in the qube with `from_untrusted_out_err(err.output, err.output)`. On the release4.3 branch, `err.output` holds only stdout, and the client library leaves stderr unread in `err.stderr` ([lines 211 to 234][qc43]). On `main`, the function first joins both streams into `err.output`, so both end up in both places ([lines 252 to 292][qcmain]). On `main`, the copy helper of the same class, `_copy_file_from_dom0()`, already passes the two streams separately.

On 16 December 2026, `main` at `3cddca7` still had the same function. The dom0 log of the qube doesn't make up for the lost stream: on 4.3.26 it says `Refreshing failed with code: 1` but not why (`logs/real_noprog_show_pipes__stock.sa_log`).

## Am I affected?

You see this only when an update fails in a run with both `--no-progress` and `--show-output`. The command `rpm -q qubes-core-dom0-linux` shows the installed version, and 4.3.26 was tested. To see the error output, run the same command without `--no-progress`.

## Setup

| Part | Details |
|---|---|
| Second run | Qubes OS 4.3.2 installed in a KVM virtual machine, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, 15 December 2026, dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e` |
| KSM | off in dom0 (`ksm=0` in `logs/01-setup.log`) and on at the host; no result here depends on timing or memory |
| dom0 packages | qubes-core-dom0-linux-4.3.26-1.fc41 and qubes-core-admin-client-4.3.36-1.fc41, unchanged (`rpm -V` clean before and after) |
| `main` code | qubes-core-admin-linux `f2120f69f8fa`, run from a copy on the Python path (`poc/SOURCES.txt`) |
| Test qube | StandaloneVM `test-standalone-sa` from fedora-44-xfce, no net qube, and a policy file that denies it the updates proxy |
| First run | bare-metal Qubes OS 4.3.2 with KSM off, dom0 kernel 6.18.64-1.qubes.fc41, the same 4.3.26 package and `main` commit, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` |

The files use same-length substitutes for qube names and lab paths to preserve byte counts.

## How to reproduce

`poc/setup.sh` creates the qube and copies the stand-in agent `poc/test_agent.py` into it. It also runs the wrapper installer from `poc/` in the qube. The wrapper replaces `/usr/bin/python3`. When dom0 starts the update agent and `/root/test_mode` exists, the wrapper runs the stand-in agent instead. Root in a template or standalone can do the same, and dom0's code stays unchanged. Without `/root/test_mode` the real agent runs, and it fails because the qube has no network.

`poc/cli_matrix.py` runs these commands on 4.3.26 and the `main` copy with each agent:

```sh
qubes-vm-update --force-update --no-progress --show-output --targets test-standalone-sa
qubes-vm-update --force-update --show-output --targets test-standalone-sa
PYTHONPATH=<copy of qubes-core-admin-linux main> python3 -m vmupdate.vmupdate <the same arguments>
```

It writes the captures, the new lines of the dom0 logs and `results/cli_real_results.json`. The results of the stand-in runs are in the [results file of the filtering record][standin]. `poc/cleanup.sh` removes the qubes and the policy file.

## Files

| Path | Content |
|---|---|
| [`captures/`](captures/) | stdout and stderr of each run, for 4.3.26 (`stock`) and `main` |
| [`logs/`](logs/) | setup, cleanup, the run lists (`02-cli-stand-in.log`, `03-cli-real.log`) and the new dom0 log lines of each run |
| [`results/`](results/) | per-run exit codes and counts of the real-agent runs |
| [`poc/`](poc/) | the scripts above |
| [`first-run/`](first-run/) | stdout and the dom0 log of the first run's failure case |

## Not covered

- No fix was tested, and nothing was sent upstream.
- Only a Fedora 44 standalone was used. Templates and Debian qubes go through the same code in dom0 but weren't run.
- The real agent exits 24 instead of 23 on `main` without `--no-progress`, because there it fails at the upgrade step. This is a difference in the agent and doesn't change the result.

[i9449]: https://github.com/QubesOS/qubes-issues/issues/9449
[qc43]: https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/vmupdate/qube_connection.py#L211-L234
[qcmain]: https://github.com/QubesOS/qubes-core-admin-linux/blob/f2120f69f8fa906698d994c68880c48a2ee87ddd/vmupdate/qube_connection.py#L252-L292
[standin]: ../QubesOS__qubes-core-admin-linux__vmupdate-qube-output-filtering/results/cli_stand-in_results.json

Models used: finding and first run by Gemini 4 Neon, verification run and text by Claude Opus 5.5.

Written with AI assistance.
