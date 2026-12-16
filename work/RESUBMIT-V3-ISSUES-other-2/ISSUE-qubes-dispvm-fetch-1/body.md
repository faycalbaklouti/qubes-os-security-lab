A compromised disposable can add files to the output directory in dom0 even when the SHA-256 check passes. The disposable controls the tar stream that dom0 unpacks. On Qubes OS 4.3.2, `--sha256` saved an extra file alongside the verified file and exited 0.

The [README](https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/README.md) says the tool brings the file into dom0 "without letting the disposable write anything else in dom0". In `--file` mode, `receive()` accepts every regular file but checks only the requested file's hash:
https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/qubes-dispvm-fetch#L132-L141

The extra files stay in the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644, and the tool doesn't execute them, so the priority is low. Until fixed, check that the requested file is alone in the output directory before using it.

PR #2 fixes it: in `--file` mode it rejects the transfer before writing anything when the stream holds anything besides the requested file. Test setup and all commands: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-dispvm-fetch__2/README.md

<details><summary>Decisive lines</summary>

`1cb87db`, `--file --sha256` from the compromised disposable:
```
Stock exit code: 0
qubes-dispvm-fetch: SHA-256 verified in dom0
qubes-dispvm-fetch: received 2 file(s), 102 bytes
       88      4 -rw-r--r--   1 user     user           58 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/artifact.txt
       89      4 -rw-r--r--   1 user     user           44 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/planted-extra.txt
```

PR #2 head `76afb78`, same disposable:
```
Patched exit code: 1
qubes-dispvm-fetch: REJECTED: unexpected archive entry in --file mode: planted-extra.txt
```

</details>

Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text, without a manual re-run.
