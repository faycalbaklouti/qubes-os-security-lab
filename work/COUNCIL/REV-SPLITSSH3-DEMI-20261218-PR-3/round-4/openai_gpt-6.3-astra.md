BLOCKING: none

NON-BLOCKING:
- Smallest fix | Read each existing option file as the vault user and reject that key if reading fails. The shared loader implements this for both callers, with minor incidental changes below.
- State ownership | `src/load-keys:35-60` owns directory traversal and error handling. `is_private_key()` at lines 13-20 filters candidates, `read_options()` at lines 23-32 distinguishes absence from failure, and lines 50-56 invoke `ssh-add` and handle its result. `src/split-ssh:78` and `src/start-agent:37-38` delegate without duplicating that work.
- Existing helpers | I searched the supplied patches, repository guide and context for `.ssh-add-option`, `runuser`, `ssh_add`, `wait_for_socket` and `TC_00_Direct`. Neither existing shell loop provided a shared reader. The patch reuses the service's `runuser` convention, the CLI's `--` separator and the existing integration fixture.
- Tests | Delete none. `tests/splitssh/tests.py:89-98` keeps one polling loop, used for sockets, key availability at line 112 and journal output at line 326. The tests at lines 269, 287 and 313 check signing refusal, reload failure and continued service loading respectively. None tests only a guard. The reordered setup at lines 292-296 no longer writes through a dangling link.
- Scope | `src/load-keys:29,45,51` replaces shell word splitting and pathname expansion with whitespace splitting and literal arguments, uses Python sorting and applies `--` to service loads too. Lines 57-59 also report empty directories in service mode. The service now exposes `ssh-add` diagnostics to the journal. Python becomes a runtime dependency. The CLI still stops on failure, the service continues, and existing test assertions remain intact.

CHOICE: n/a

VERDICT: ship
