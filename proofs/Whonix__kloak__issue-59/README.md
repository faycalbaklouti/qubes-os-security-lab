# kloak: the injection table and the AppArmor check behind Whonix/kloak#59

These are injection tests of the script that finds the Wayland compositor for kloak, and a check of the shipped kloak AppArmor profile in enforce mode. The script is `find_wl_compositor`. They ran on a Linux host, not in a Whonix VM. On kloak `bf7ab35`, a newline in the Wayland socket name or in the runtime directory added an extra line to the environment that kloak starts with. With the patch tested here, every such entry was rejected. The issue is [Whonix/kloak#59](https://github.com/Whonix/kloak/issues/59). [The record of Whonix/kloak#60](../Whonix__kloak__60/README.md) has the end-to-end test in a Debian 13.8 guest. On 18 December 2026 the issue and the pull request were open.

## What the logs show

| File | What it shows |
|---|---|
| [`kloak-table-prefix.txt`](kloak-table-prefix.txt) | kloak `bf7ab35` before the fix: `4 failing case(s)`. A newline or a trailing newline, in the socket name or in the runtime directory, adds an extra line such as `LD_PRELOAD=libx.so`. |
| [`kloak-table-a3patch.txt`](kloak-table-a3patch.txt) | the patch tested here: `0 failing case(s)`. Normal and named sockets are accepted. Socket names with a newline, a space, a quote or a backslash are rejected, and so are directories with a newline, a space or a dollar sign. |
| [`kloak-apparmor-enforce.txt`](kloak-apparmor-enforce.txt) | with the shipped `/usr/bin/kloak` profile in enforce mode, a preload library from the test directory isn't loaded, and the kernel logs an AppArmor `DENIED` for it. Without the profile, the same library loads. |

In the AppArmor log, the library that loads without the profile prints `PRELOAD_CONSTRUCTOR_RAN`.

Only lab host names, addresses and instance IDs were changed in the logs. Paths refer to the test machine's scratch directories.

| File | Bytes |
|---|---|
| [`kloak-table-prefix.txt`](kloak-table-prefix.txt) | 4003 |
| [`kloak-table-a3patch.txt`](kloak-table-a3patch.txt) | 2133 |
| [`kloak-apparmor-enforce.txt`](kloak-apparmor-enforce.txt) | 857 |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
