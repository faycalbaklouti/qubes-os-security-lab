# systemcheck#7: sudo allowed four log commands without a password (container checks)

With the sudoers file of systemcheck, sudo reported four log commands as allowed for the user without a password, although privleap restricts those commands to the systemcheck account. These checks ran `visudo -c` and `sudo -n -l` in a Debian trixie container against the shipped file and two patched versions. The version `v2` refuses the four commands and keeps the rules that the helper-scripts fallback needs.

The results are in [`systemcheck.log`](systemcheck.log).

Issue: [Kicksecure/systemcheck#7](https://github.com/Kicksecure/systemcheck/issues/7), open on 18 December 2026. It now links the [v3 record](../Kicksecure__systemcheck__issue-7-v3/README.md) as its evidence, and the fix is in [Kicksecure/systemcheck#8](https://github.com/Kicksecure/systemcheck/pull/8).

## Result

All three files passed `visudo -c`. For each command, the table names the files with which `sudo -n -l` reported it as allowed. With the other files it was denied. From [`systemcheck.log`](systemcheck.log):

| Command | Allowed with |
|---|---|
| `journalctl --boot --no-pager` | upstream only |
| `journalctl --boot --no-pager --priority=0..4` | upstream only |
| `dmesg` | upstream only |
| `apparmor-info --boot` | upstream only |
| `onion-time-pre-script` as `sdwdate`, a fallback rule | upstream and `v2` |
| `fuser` on the dpkg and apt locks, a fallback rule | upstream and `v2` |
| `test -x /usr/bin/test`, the probe of `check_sudo` | all three |
| `anondate --verbose` | upstream and `v2` |

The first four rows are the commands that privleap restricts to the account `systemcheck`. The two fallback rules are used by the sudo fallback of helper-scripts when privleapd is unreachable, so they should stay allowed. `sub-f2` also refused those, and `v2` keeps them. `v2` still allows the time tool as `anondate --verbose`.

The file [`test_results.log`](test_results.log) holds a regression suite for four repositories. Its systemcheck part fails without the patch and passes with it:

```text
REPOSITORY: systemcheck (53be64f2657bc055d1c730dafa3f8c9b56f6536e)
==================================================================
--- [1/2] PRE-FIX (expecting FAIL) ---
FAIL [SC-1a]: etc/sudoers.d/systemcheck grants user direct NOPASSWD access to raw kernel/journal logs, bypassing privleap log-checker (security-misc#253)
FAIL [SC-1b]: etc/sudoers.d/systemcheck grants unrestricted-argument NOPASSWD access to /usr/sbin/anondate
PRE-FIX EXIT CODE: 1
--- [2/2] APPLY PATCH (systemcheck.diff) & POST-FIX (expecting PASS) ---
PASS: All systemcheck sudoers / privleap log-isolation boundary checks passed.
POST-FIX EXIT CODE: 0
```

SC-1b checks the `anondate` rule for unrestricted arguments, and it passes with the patch of that suite. In the container check above, `v2` still allows `anondate --verbose`. The logs don't show which sudoers file or arguments SC-1b used.

## Not covered

- A Whonix or Kicksecure qube. The live test of the fix on Qubes-Whonix 18 is in the records of the pull request.
- Running the commands. `sudo -n -l` only reports whether sudo would allow each one.

## Files

The files are unchanged copies from the test run, with no lab host names, addresses or instance IDs in them.

| File | Bytes |
|---|---|
| [`test_results.log`](test_results.log) | 3861 |
| [`systemcheck.log`](systemcheck.log) | 2239 |

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
