# qubes-dispvm-fetch --sha256 writes extra files from the disposable into dom0 next to the verified file [sec:low]

A compromised disposable can write extra files into dom0 during `qubes-dispvm-fetch --sha256 <hex> <url>`, because the disposable writes the tar stream that the tool unpacks in dom0. On Qubes OS 4.3.2, current main (`1cb87db`) printed `SHA-256 verified in dom0` and exited 0. It also wrote `planted-extra.txt` next to the verified `artifact.txt`.

The README says the tool brings the file into dom0 "without letting the disposable write anything else in dom0". In `--file` mode, `receive()` accepts every regular file in the stream, but it checks the hash of the requested file only:
https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/qubes-dispvm-fetch#L132-L141

The extra files go into the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644, and nothing runs them, so I think the priority is low. Until this is fixed, make sure the output directory holds only the requested file before you use it.

To reproduce, run `qubes-dispvm-fetch --sha256 <hex> <url>` in dom0 with a disposable that adds a second file to the tar stream it sends back. Any code running in the disposable can do that. I used a throwaway disposable template that was set up to add `planted-extra.txt`.

Expected: only the requested file is written, or the transfer is rejected.
Actual: both files are written, and the tool reports success.

PR #2 fixes this. In `--file` mode it rejects the transfer when the stream holds anything besides the requested file, so nothing gets written. Normal `--file --sha256` downloads and `--git` clones still worked on the same dom0.

Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-dispvm-fetch__2/README.md

<details><summary><strong>Decisive lines</strong></summary>

Stock `1cb87db`, `--file --sha256` from the compromised disposable:
```
Stock exit code: 0
qubes-dispvm-fetch: SHA-256 verified in dom0
qubes-dispvm-fetch: received 2 file(s), 102 bytes
-rw-r--r--   1 user     user           58 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/artifact.txt
-rw-r--r--   1 user     user           44 Dec 12 10:07 /home/user/test-qdf-out/stock-attack/20261212-100720-artifact.txt/planted-extra.txt
```

PR #2 head `76afb78`, same disposable:
```
Patched exit code: 1
qubes-dispvm-fetch: REJECTED: unexpected archive entry in --file mode: planted-extra.txt
```

</details>

Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text; no person re-ran the steps by hand.
