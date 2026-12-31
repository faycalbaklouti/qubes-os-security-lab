# Update pipeline and Salt runner fixes

Six small fixes in three repositories, for update tools and the Salt runner that report success after a failure or change the command they were given. Tests are in their own commits where the repository has a place for them. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-admin-linux` | `qubes-dom0-update --just-print-progress` with an UpdateVM whose template is older than 4.4 pipes `qvm-run` into `sed` and stores the exit status of `sed`. A failed download counts as a success. The Qubes Update tool shows dom0 as updated, and the script goes on to install packages that an earlier run left in the cache. | Read the status of `qvm-run` from `PIPESTATUS`. |
| `qubes-core-admin-linux` | When copying the update agent to a qube fails, `vmupdate` logs the error and runs the entrypoint in the qube anyway. If an agent from an earlier run is still there, it runs and the Qubes Update tool gets `done success`. | Return the result of the transfer. |
| `qubes-core-admin-linux` | A command in a qube that `qrexec-client` reports as killed by signal N has the return code -N. `ProcessResult` keeps the highest code, starting at 0, so the failure is dropped. A killed transfer or update agent is reported as a success. | Convert the return code to 128 + N, as a shell does. |
| `qubes-core-agent-linux` | `upgrades-installed-check` runs `apt-get -s upgrade` on Debian and Whonix, while `qubes-vm-update` installs with `dist-upgrade`. Updates that need a new package, such as a kernel with a new ABI, are held back by `upgrade`. The check says everything is installed and dom0 clears `updates-available` for the qube. | Simulate `dist-upgrade`. |
| `qubes-mgmt-salt` | When `qrexec-client` for `qubes.SaltLinuxVM` is killed by signal N, `qubesctl` prints `ERROR` for the qube and exits with 0, because the runner keeps the highest exit code and starts at 0. | Convert the return code to 128 + N, like `exit_on_signal()` in the same file. |
| `qubes-mgmt-salt` | `qubes.SaltLinuxVM` reads the command with `read` and no `-r`. A backslash in an argument is removed, and an argument with a newline is cut off, so `eval` fails on an open quote. | Read the qube name with `read -r` and the rest of the input with `cat`. |

The fixes are independent. The two `vmupdate` fixes and their tests can be separate pull requests.

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| `h01_dom0_update_progress.py` | the real download part of `qubes-dom0-update`, with a `qvm-run` that fails | the script goes on to receive the updates | the script prints `done error` and exits with 1 |
| `h02_vmupdate_transfer.py` | the real `UpdateAgentManager` and `QubeConnection` with a qube where creating the agent directory fails or is killed | the old agent runs and the final status is `success` | nothing else runs and the final status is `error` |
| `h03_upgrades_check_dist_upgrade.py` | the real `upgrades-installed-check` with an `apt-get` that holds a kernel back from `upgrade` | prints `true` | prints `false` |
| `h04_salt_runner_and_rpc.py` | the real `ManageVM.salt_call()` and `ManageVMRunner.collect_result()`, and the input and `eval` lines of the real `qubes.SaltLinuxVM` | exit status 0 after a kill, and the arguments are changed | exit status 137, and the arguments arrive as sent |

The unit tests are in `vmupdate/tests/` of `qubes-core-admin-linux`. Three of them fail on the base commit and pass with the fixes.

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system. The harnesses use stand-ins for the other tools, for the qube and for the Salt libraries. Two harnesses copy lines of the real scripts and run them with bash. The Salt harness runs only the input lines and the eval line of the RPC script, because the rest of that script removes the `/srv` directory.

Dom0 update with progress output and an old UpdateVM template now prints an error when it only checks for updates and finds some, because the status of the download is 100 then. No tool in these repositories uses the check-only and progress options together.

The agent repository and the Salt repository have no test commit. A unit test for the Debian check needs stand-ins for apt-get and for the path of the Debian version file. The Salt repository has no test fixtures.

## Earlier work and overlap

I left out findings that existing pull requests or earlier patches already cover, and findings that need a decision from the maintainers or a test setup I do not have.

| Topic | Existing work | Why it is not patched here |
|---|---|---|
| Progress values outside 0 to 100 in `vmupdate` and the Qubes Update tool | `QubesOS/qubes-core-admin-linux#250` and `QubesOS/qubes-desktop-linux-manager#363` | Different input. These patches handle return codes and the transfer. |
| Which keys verify the packages of `qubes-dom0-update` | `QubesOS/qubes-core-admin-linux#254` | Different code path. The key checks are not touched here. |
| Reused management disposables and truncated `disp-mgmt-` names | `QubesOS/qubes-mgmt-salt#50` | Different code. `salt_call()` is changed only where it takes the return code. |
| `50-config-updates.policy` rules for Whonix in Global Config | an earlier set of patches for `qubes-desktop-linux-manager` that always saves the `@tag:whonix-updatevm` rule | Both change `UpdateProxy.save()`. I left Global Config and the Whonix Salt state alone to avoid a conflict. |

Findings without a patch:

- The Whonix Salt state puts a rule for all templates at the top of the update policy file, above per-template exceptions. Its description says every template updates through sys-whonix, so the first match is intended. Appending the rule instead would turn the state into a no-op once Global Config has written a rule for `sys-net`.
- The change check of the update proxy page in Global Config compares the saved exceptions with all but the last two rules. That is wrong for a file with three stock rules. It sits in the same function as the Global Config patches above, so it waits for them. A `None` in the set of new update proxies has no effect, because no qube equals it.
- When the shutdown of a qube that vmupdate started fails, `update_qube()` sends a second done message for it. The progress loop counts both and can stop while other qubes still update. A fix needs a test of that loop with more than one qube.
- The DNF5 agent loads the configuration file after it sets the Whonix proxy and disables plugins. I cannot tell without `libdnf5` whether the file then overrides the values set in code, so there is no patch.
- Dom0 update gives the log directory in the UpdateVM to the UpdateVM user, and vmupdate later opens a file there as root. This matters only for an UpdateVM without passwordless root. It needs a decision on where the log goes.
- On Arch and Alpine, the update check service does not read the profile script that sets the update proxy, so the package tools ignore the proxy. A fix needs a way to set the proxy for services without a login shell, and a test on both templates.
- Management disposables get no `retcode_passthrough` option, so salt-ssh may exit with 0 after a failed state. Turning it on changes the exit status of every qubesctl run. It needs a live check with salt-ssh.
- Running qubesctl with no command, and with the options to skip dom0 and target all qubes, makes the worker raise `IndexError`. The pool drops the error. Refusing the empty command when the arguments are parsed is a design choice for the maintainers.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the four harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am` and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series.

Run it with `REPOS_SEARCH_PATH=/path/to/checkouts ./verify.sh`. It needs git, bash and Python with pytest, PyYAML and the dependencies of the admin client.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Neon reviewed.
