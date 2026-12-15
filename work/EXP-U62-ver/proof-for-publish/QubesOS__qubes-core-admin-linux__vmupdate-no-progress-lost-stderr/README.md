# qubes-vm-update --no-progress --show-output hides why an update failed (4.3.26) [bug:low]

A failed qube update, run with the no-progress and show-output options, prints the standard output of the qube twice and drops its error output on Qubes OS 4.3.26. So the message that says why the update failed never appears. The command is `qubes-vm-update --no-progress --show-output`. On the `main` branch, both streams appear, but every line is printed twice and the error lines also appear as `:out:` lines. Without `--no-progress`, both versions show each line once.

It isn't a security issue. It only changes how the output of a qube about its own update is shown in dom0.

## Cause

The update command handles a failed command in the qube with `from_untrusted_out_err(err.output, err.output)`. On `release4.3`, `err.output` holds only the standard output. The error output sits unused in `err.stderr`. On `main`, the function first puts both streams together into `err.output`, so they end up in both places. The code is `_run_command_and_wait_for_output()` in `vmupdate/qube_connection.py`. On `main`, the copy step next to it already passes the two streams separately.

## Result

| Run | 4.3.26 | `main` |
|---|---|---|
| Stand-in agent prints one stdout and one stderr line, exits 24 | stdout line under `:out:` and again under `:err:`, stderr line missing | both lines under `:out:` and again under `:err:` |
| Real agent fails because the qube has no network, exits 23 | "Refreshing package info" twice, "Failed to download metadata" missing | every line twice, the errors also under `:out:` |
| The same failure without `--no-progress` | each line once, the error is shown | each line once, the error is shown |

The output pasted in QubesOS/qubes-issues#9449 shows the same pattern on R4.2.2 with qubes-vmupdate 4.2.28. After a failed run with these options there, the block of `cfm-d12:err:` lines repeats the `cfm-d12:out:` block line for line. That issue is about a different error and doesn't mention this.

<details><summary>Real agent, no network, 4.3.26, with --no-progress --show-output (exit code 23)</summary>

```
standalone:out: Refreshing package info
standalone:out: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
standalone:out: 
standalone:err: Refreshing package info
standalone:err: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
standalone:err: 
```

</details>

<details><summary>The same failure, 4.3.26, with --show-output only (exit code 23)</summary>

Long lines are cut at 200 characters here. The full output is in `captures/real_show_pipes__stock.stdout`.

```
standalone:out: Refreshing package info
standalone:out: Removed 0 files, 0 directories (total of 0 B). 0 errors occurred.
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.777: Error while parsing metalink
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.778: LRO_METALINKURL processing failed: Parse error at line: 1 (Document is empty
standalone:err: )
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.778: Error while parsing metalink
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.779: LRO_METALINKURL processing failed: Parse error at line: 1 (Document is empty
standalone:err: )
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.779: Error while parsing metalink
standalone:err: (process:5148): librepo-WARNING **: 03:41:43.779: LRO_METALINKURL processing failed: Parse error at line: 1 (Document is empty
standalone:err: )
standalone:err: Failed to download metadata (metalink: "https://mirrors.fedoraproject.org/metalink?repo=updates-released-f44&arch=x86_64") for repository "updates": Download failed: Curl error
standalone:err: Failed to download metadata (metalink: "https://mirrors.fedoraproject.org/metalink?repo=updates-released-f44&arch=x86_64") for repository "updates": Download failed: Curl error
standalone:out: 
standalone:err: 
```

</details>

<details><summary>Stand-in agent, 4.3.26 and main, with --no-progress --show-output (exit code 24)</summary>

```
# 4.3.26
standalone:out: U62V_FAIL_STDOUT: package manager said something
standalone:out: 
standalone:err: U62V_FAIL_STDOUT: package manager said something
standalone:err: 

# main
standalone:out: U62V_FAIL_STDOUT: package manager said something
standalone:out: U62V_FAIL_STDERR: Error: cannot download repomd.xml
standalone:out: 
standalone:err: U62V_FAIL_STDOUT: package manager said something
standalone:err: U62V_FAIL_STDERR: Error: cannot download repomd.xml
standalone:err: 
```

</details>

## How it was tested

The runs used Qubes OS 4.3.2 installed in a KVM virtual machine, with Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41. KSM was on at the host and off in dom0, and nothing here depends on timing or memory. The installed qubes-core-dom0-linux-4.3.26-1.fc41 and qubes-core-admin-client-4.3.36-1.fc41 stayed unchanged, with `rpm -V` clean before and after. The `main` runs used qubes-core-admin-linux `f2120f69f8fa`, the upstream head on 15 December 2026, from a copy on the Python path.

The qube is a throwaway StandaloneVM cloned from fedora-44-xfce. It has no network, and a policy file denies it the updates proxy. The excerpts call it `standalone`, and the raw files use its throwaway name from the lab. For the stand-in runs, a wrapper replaced `/usr/bin/python3` in the qube and ran `poc/u62v_agent.py` instead of the update agent that dom0 copies in. The real-agent runs removed the mode file of the wrapper, so the normal agent ran.

```
qubes-vm-update --force-update --no-progress --show-output --targets <standalone>
qubes-vm-update --force-update --show-output --targets <standalone>
PYTHONPATH=<qubes-core-admin-linux main> python3 -m vmupdate.vmupdate <same arguments>
```

The script `poc/cli_matrix.py` runs these commands and writes the files in `captures/`.

## Not covered

No fix was tested, and nothing was sent upstream. Only a Fedora 44 standalone was used, and templates and Debian qubes go through the same code in dom0. The log of the agent, which dom0 copies into `/var/log/qubes/update-<qube>.log`, still says that the refresh failed (`Refreshing failed with code: 1`). It doesn't say why, because the dnf error is only in the lost stream.

Models used: finding by Gemini 4 Neon, verification and text by Claude Opus 5.5.

Written with AI assistance.
