A compromised disposable, the one qubes-dispvm-fetch starts to fetch the URL, controls the tar stream it sends back to dom0. During a `--file` download it can add files to the output directory under `~/QubesIncoming/dispvm-fetch/`. On Qubes OS 4.3.2 the stock tool printed "SHA-256 verified in dom0" and wrote `planted-extra.txt` next to the requested `artifact.txt`. `receive()` doesn't compare entry names with the requested file, and with `--sha256` dom0 hashes only that file, so other files pass along with it.

The first commit passes the requested name to `receive()` in `--file` mode and rejects the whole transfer if an entry has another name. Entries accepted before the offending one are only in the staging directory, which the tool already deletes on rejection, so nothing reaches the output directory. The check sits next to the entry limit, with the other rules on untrusted entries. It compares the name rather than counting files, so a single file sent under another name is refused too. Git clones and auto-detected downloads are unchanged. The second commit adds three `--file` cases to the suite, and the README gets a line for the rule.

The extra files stay inside the new output directory with mode 0644, and the tool never runs them, which is why I tagged this low.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 as the dom0 user, with real unnamed disposables from a compromised template whose `curl` wrapper writes `planted-extra.txt` next to the download. Stock `main` (1cb87db) printed "SHA-256 verified in dom0", exited 0 and left both files in the output directory; this branch printed "REJECTED: unexpected archive entry in --file mode: planted-extra.txt", exited 1 and left it empty. With a clean disposable, a `--sha256` download is verified and writes one file, a `--git` clone and an auto-detected clone of the same repository both write `README.md` and `src/main.c`, and no disposable is left behind. `tests/run-tests.sh` passes 28 of 28 on this branch, and the two new cases `download-extra` and `download-renamed` fail on `main` and with the fix reverted. I did not test public HTTPS remotes, since the test qubes have no internet access and fetched over plain HTTP with `--allow-http`, or templates other than Fedora 44; full logs, scripts and suite runs are at PROOF_URL.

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
