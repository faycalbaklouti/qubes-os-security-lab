# QSC-08 correctness spot check

Reviewed all 32 functions listed for QSC-08. Six had a missed functional defect, nine had a limited correctness or diagnostics note, and 17 agreed with the first pass. The input TSV has 32 rows labeled `QSC-08`, not the 33 named in the request. No row was substituted from another batch.

GPT 6.2 Sol checked the functions in the `r44` snapshot and traced nearby callers where needed. This was an ordinary correctness review. The local checks below did not run the code end to end on Qubes OS.

## Missed defects

| Function | Source | What breaks |
| --- | --- | --- |
| `DownloadCommand._get_pkg_objs_debuginfo` | `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:225` | `--debuginfo --resolve` looks up only the requested packages. It never runs the resolver, so dependencies' debuginfo is omitted. The ordinary RPM path honors `--resolve` at lines 196–205. |
| `qubes.Backup` | `qubes-core-agent-linux/qubes-rpc/qubes.Backup:9` | Two successful backups targeting the same directory in the same second get the same filename. The `dd` at line 11 replaces the first backup instead of preserving both. |
| `qubes.PostInstall` | `qubes-core-agent-linux/qubes-rpc/qubes.PostInstall:26` | The loop does not retain a hook failure. If a later hook succeeds, the caller sees success even though an earlier hook failed. |
| `pid_callback` | `qubes-core-agent-linux/qubesagent/xdg.py:73` | Any child exit stops the shared wait loop. A desktop entry that launches one process per file can return from `launch(wait=True)` while another process is still running. |
| `qubes.UpdateAppMenusFor` | `qubes-desktop-linux-common/qubesappmenus/qubes.UpdateAppMenusFor:10` | When run as root, an empty `qubes` group member list or a failed lookup skips the update but reports success. |
| `sanitize_string_from_vm` | `qubes-app-linux-split-gpg/src/gpg-common.c:239` | The text check rejects UTF-8 beginning with `0xF4` even when the continuation bytes fit the accepted UTF-8 grammar. The branch at lines 209–215 never sets the length returned by the helper. |

## Clean with notes

| Function | Source | Limitation |
| --- | --- | --- |
| `FeatureRequestAction.__call__` | `qubes-core-agent-linux/misc/qvm-features-request:69` | Reusing the parser carries features forward through the shared default. A later parse with no feature arguments can iterate retained keys as request tokens. The normal CLI parses once. |
| `DownloadCommand.configure` | `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:82` | An otherwise valid `--all-mirrors` invocation without `--url` is accepted, but the option does nothing in download mode. |
| `copy_and_return_nonemptiness` | `qubes-core-agent-linux/qubes-rpc/qopen-in-vm.c:56` | A close-time write error is ignored. The caller at lines 82–87 can still rename the temporary file over the original. |
| `qubes.WaitForRunningSystem` | `qubes-core-agent-linux/qubes-rpc/qubes.WaitForRunningSystem:6` | If the diagnostic command also fails, `set -e` returns its status instead of the saved readiness status. The RPC still fails. |
| `close_log_backend` | `qubes-core-agent-linux/qubes-rpc/vm-log.c:180` | A file-backend close error is not reported. File writes are unbuffered, but this still loses errors reported only at close. |
| `FirewallWorker.log_error` | `qubes-core-agent-linux/qubesagent/firewall.py:290` | The fallback UID does not replace the missing username passed to `runuser`. No desktop notification is delivered in that case, although the error is logged. |
| `Appmenus.set_default_whitelist` | `qubes-desktop-linux-common/qubesappmenus/__init__.py:676` | `[]` is stored as an empty string, which the getter at line 685 returns as `['']`. The current CLI prints the same output for both lists. |
| `dup_over_fd` | `qubes-app-linux-split-gpg/src/gpg-common.c:492` | The error path correctly exits but names `dup2`, rather than the `fcntl(F_DUPFD_CLOEXEC)` call that failed. |
| `load_config_files` | `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1505` | `ConfigParser.read` skips files on I/O errors. Ignoring its return value makes an existing unreadable file look absent, so settings such as `debug_log` can be skipped without a diagnostic. |

## Local checks

- Ran the indexed argparse action twice in one parser. The second parse retained the first feature; a subsequent empty parse returned status 2.
- Ran the indexed DNF method against a fake package query with resolution requested. It returned the direct debuginfo match without invoking the resolver. No DNF repository was used.
- Ran the backup script twice against an isolated temporary directory with a fixed clock and stubbed sync. The second write replaced the first file. A POSIX shell status check confirmed the hook-loop behavior. The readiness script and menu-update script were checked with stub commands.
- Used local GIO with a harmless desktop entry that spawned two children. The wait loop returned while the slower child was still running.
- Compiled the unchanged UTF-8 helpers with `-Wall -Wextra -Werror` and called them with benign text. ASCII and U+1F642 passed; U+100000 returned status 1.
- Exercised the stdout drain helper with cancellation, resume, and connection loss. All three checks passed.
