# Nine small fixes for Kicksecure and Whonix, each with a before and after check

Each fix below fails its check on the current upstream code and passes once its patch is applied. The patches are plain `git am` patches, so anyone can re-run them.

| Repository | What was wrong | Fix |
|---|---|---|
| tb-updater | `version-validator` measured the length of a symlink's text instead of the file that `version-parser` left behind, so the 20 byte limit did not apply to the file it then read. A deleted file or a directory made the second `safe-rm` fail, which stopped callers that run with `set -o errexit`. The error branches also dumped a file name with two trailing spaces. | Whatever the exit code of `version-parser`, reject output that is not a regular file and return. Dump the real file name. |
| systemcheck | `check_tor_running` runs as root and read `/run/tor/tor.pid`, which `debian-tor` controls. A symlink there leaked a file through the error message of `kill`, and pid `0` reported Tor as running. | Refuse a symlink, read at most 32 bytes without following a symlink or waiting on a FIFO, accept only a positive number. |
| timesanitycheck | The AppArmor profile failed to load when `local/usr.bin.timesanitycheck` did not exist. | Include it only if it exists. |
| sdwdate | `MAX_FAILURE_RATIO=nan` made the failure calculation raise `ValueError`, and values outside 0 to 1 were accepted. | Use the default 0.34 unless the value is between 0 and 1. |
| sdwdate-gui | After a reconnect the client skipped its Tor status message, because it cleared the last sent value after sending. The restarted server kept Tor as unknown. | Clear the value before sending. |
| kloak | `device_supports_sensitive_events` stored `ERANGE` in a local variable, so its warning ended in `Success`. | Set `errno`. |
| kloak | systemd read `~memfd_create` in the middle of a `SystemCallFilter=` line as an unknown syscall, so the deny rule never applied. | Give it its own directive. |
| genmkfile | `version-bump-calculate` turned `1.10` into `2.0` and `2.10.9` into `3.0.0`. | Carry only from a part that equals 9. |
| anon-shared-build-apt-sources-tpo | `tpo_keys_add` turned on `set -x` and never turned it off, so the rest of the maintainer script was traced. | Remove it. |

## Commits

The commits come out the same on every machine, so `verify.sh` compares them with these hashes and with `trees.json`.

| Repository | Base commit | Patch commits | `HEAD^{tree}` |
|---|---|---|---|
| tb-updater | `8616b1fbbd6e0070fcd9964936055a3dc0fdba51` | `00a286a1d9b3fc0ca408b8f51b06f3a2976bbb71` | `8b3d369cbbe2a1a70cd787f04b56023d0f2c3776` |
| systemcheck | `53be64f2657bc055d1c730dafa3f8c9b56f6536e` | `1f8c3b22bf6831d559161f755fdb4c68c86e652b` | `8358b1b0a2509c1509ae9fb8e279ca1c1b7ca99e` |
| timesanitycheck | `78a15a723e6c50637ec58cccaf15670072e62f12` | `59ee39d4dff4d3b6ca621d9ffee0b40814d140a3` | `dadf43cd0f4b7f1c79b8f4c53c96ffc725369bfa` |
| sdwdate | `631d765a8027c694c247765c777d57f79eb6a239` | `c4ac86097443353b6fe9e1d3c85b1985f911cdd0` | `176309dc9e618f8a52c5628445c2055bf2d3226c` |
| sdwdate-gui | `3b694602a5410216238ec145d9298828e1d9b232` | `49a1bb8365c829f2629a3bc36792741d167e02d1` | `67cc3cde0d009c87be270256ce4b9e07ae3243b7` |
| kloak | `bf7ab35694247ae2b122b64f05b6edf88013e8cd` | `f58adf585f7e9b5459f388d6b1816867bea66d36`<br>`90e0c4c9f08cf36243bfe5e809f547f30480e57c` | `2ccefc9cd2969372018e5bec4052fdabaf77eb34` |
| genmkfile | `606fe2fa1665f2cceabea72bb78bdeeedde5f73d` | `ee9f7a4b4d925812d83ef62c86f7ed089ce1d260` | `0f282dfed5cf6649110314ac755bde53a108bcf2` |
| anon-shared-build-apt-sources-tpo | `09940ba61ad727b7762011b6a2742a51bca656a8` | `eac3fffc430ba69f38e4f6a1680579f688a5bfa9` | `73f2853fad20eda0695deeeb228c283a990bd251` |

## Run it

```
REPOS_DIR=/path/to/clones ./verify.sh
```

`REPOS_DIR` holds one clone per repository, named as in the table, with the base commits from `trees.json` in their history. For each repository the script does three things:

1. It clones the base commit and runs the check from `harnesses/`, which must fail.
2. It applies the patches with `git am --committer-date-is-author-date` and compares every commit and tree hash with `trees.json`.
3. It runs the same check again, which must pass.

A passing run ends `verification.log` with `ALL CHECKS PASSED`. The log in this folder comes from one such run.

The kloak check compiles the real kloak source with warnings as errors and the address and undefined behavior sanitizers, and replaces only the libevdev device call. The other checks run the changed scripts and Python modules, and let the AppArmor parser and systemd read the changed profile and unit.

## Not tested

Every check runs on the changed files in a scratch directory. None ran inside a Qubes qube, a Whonix gateway or a Wayland session, so the effect of the stricter kloak unit on a running kloak is not shown. The sdwdate-gui check replaces two libraries and the network socket with stand-ins. The repositories keep their own tests elsewhere, so no test files are added to them.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Finding the issues | Gemini 4 Carbon and Gemini 4 Neon |
| Patches, checks, `verify.sh` and this page | Claude Sonnet 5.5 |
| Independent review, three rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon and Gemini 4 Neon found the issues, Claude Sonnet 5.5 wrote the patches, checks and this page, and Gemini 4 Neon reviewed every round, without hand checks.
