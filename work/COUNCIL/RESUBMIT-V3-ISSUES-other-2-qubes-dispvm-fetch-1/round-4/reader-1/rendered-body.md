A compromised disposable controls the tar stream dom0 unpacks and can add files to dom0's output directory even when the SHA-256 check passes. On Qubes OS 4.3.2, `--sha256` saved an extra file alongside the verified file and exited 0.

The [README](https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/README.md) says the tool imports the file into dom0 "without letting the disposable write anything else in dom0". In `--file` mode, `receive()` accepts every regular file but checks only the requested file's hash:
https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/qubes-dispvm-fetch#L132-L141

Priority is low: extra files stay in the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644, and the tool doesn't run them. Until fixed, check the output directory for other files before using the requested file.

PR #2 fixes it. Setup and all commands: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/arkenoi__qubes-dispvm-fetch__2/README.md

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.
