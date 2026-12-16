A compromised disposable fetching the URL controls the tar stream it sends back to dom0. During a `--file` download it can add files to the output directory under `~/QubesIncoming/dispvm-fetch/`. On Qubes OS 4.3.2 the stock tool printed "SHA-256 verified in dom0" and wrote `planted-extra.txt` next to the requested `artifact.txt`. `receive()` doesn't check entry names against the requested filename. With `--sha256`, dom0 hashes only the requested file.

In `--file` mode, `receive()` now rejects the whole transfer if any entry name differs from the requested filename. On rejection, the tool deletes the staging directory, so even earlier entries never reach the output directory. Checking the name also catches a single renamed file, which counting files would miss.

I tagged this low because the extra files stay in the new output directory with mode 0644 and the tool never runs them.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 as the dom0 user, with real unnamed disposables from a compromised template whose `curl` wrapper writes `planted-extra.txt` next to the download. Stock `main` (1cb87db) printed "SHA-256 verified in dom0", exited 0 and left both files in the output directory; this branch printed "REJECTED: unexpected archive entry in --file mode: planted-extra.txt", exited 1 and left it empty. With a clean disposable, a `--sha256` download is verified and writes one file, a `--git` clone and an auto-detected clone of the same repository both write `README.md` and `src/main.c`, and no disposable is left behind. `tests/run-tests.sh` passes 28 of 28 on this branch, and the two new cases `download-extra` and `download-renamed` fail on `main` and with the fix reverted. I did not test public HTTPS remotes, since the test qubes have no internet access and fetched over plain HTTP with `--allow-http`, or templates other than Fedora 44; full logs, scripts and suite runs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/bc1cc28e08ba063e37e7fabe2da09b4925911db7/proofs/arkenoi__qubes-dispvm-fetch__2-r2/README.md.

</details>

<details><summary>Decisive lines</summary>

Stock, compromised disposable:

```
$ qubes-dispvm-fetch --dispvm dvm-compromised --dest /home/user/proof/out-before --allow-http --sha256 b0e5ea47e48aacabcb09ddf62a78538b1d4d38bbc9e8b53a802313a42c5113df http://10.137.0.24:8000/artifact.txt
qubes-dispvm-fetch: SHA-256 verified in dom0
qubes-dispvm-fetch: received 2 file(s), 79 bytes
exit code: 0
-rw-r--r-- user     41 20261216-041337-artifact.txt/artifact.txt
-rw-r--r-- user     38 20261216-041337-artifact.txt/planted-extra.txt
```

This branch, same disposable:

```
$ qubes-dispvm-fetch --dispvm dvm-compromised --dest /home/user/proof/out-after --allow-http --sha256 b0e5ea47e48aacabcb09ddf62a78538b1d4d38bbc9e8b53a802313a42c5113df http://10.137.0.24:8000/artifact.txt
qubes-dispvm-fetch: REJECTED: unexpected archive entry in --file mode: planted-extra.txt
exit code: 1
files in dom0 under /home/user/proof/out-after:
```

</details>

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, and ran the tests on Qubes OS 4.3.2, without a manual re-run.
