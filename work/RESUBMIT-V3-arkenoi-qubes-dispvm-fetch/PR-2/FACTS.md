# FACTS: arkenoi/qubes-dispvm-fetch#2

Title: Accept only the requested file in --file mode [sec:low]
Repository: arkenoi/qubes-dispvm-fetch, one maintainer (arkenoi). The tool is one Python file that runs in dom0.
Commits: 1. "Accept only the requested file in --file mode" (the fix and one README line), 2. "Test --file downloads with an extra or renamed file" (three test cases, README "Tests").

## Security grounds (first in the text)

- Attacker: a compromised disposable, the one qubes-dispvm-fetch starts to fetch the URL. The tool's README treats everything coming out of the disposable as untrusted and promises to bring the download into dom0 "without letting the disposable write anything else in dom0".
- What the attacker controls: the tar stream the disposable sends back to dom0.
- Boundary: disposable to dom0. The extra files are written into dom0, in the new output directory under `~/QubesIncoming/dispvm-fetch/`.
- Precondition: the user runs a `--file` download. `--sha256` implies `--file`. Git clones and auto-detected downloads are not affected.
- What was shown, on what: on Qubes OS 4.3.2, the stock tool printed "SHA-256 verified in dom0" and wrote `planted-extra.txt` next to the requested `artifact.txt`.
- Limits: the extra files stay inside the new output directory with mode 0644, and the tool never runs them. That is why the priority is low.

## Cause

`receive()` doesn't compare entry names with the requested file. In `--file` mode, `main()` hashes and checks only the requested file, so other files pass along with it.

## The change

- `main()` passes the requested name to `receive()` in `--file` mode.
- `receive()` rejects the whole transfer if an entry has any other name: "unexpected archive entry in --file mode: <entry>".
- Entries accepted before the offending one are only in the hidden staging directory, which the tool already deletes on any rejection. So nothing reaches the output directory.
- The README's "How it works" list gets one line for the rule.
- Git clones and auto-detected downloads are unchanged.

## Why this design (only if a maintainer would ask)

`receive()` already holds every rule on untrusted entries (names, `.git`, links, special files, limits), so the check goes there, next to the entry limit. Comparing the name, not counting files, also refuses a single file sent under another name.

## Verification (goes into the testing fold)

- Where: Qubes OS 4.3.2 on bare metal (Xen 4.19.6, `qubes-core-dom0` 4.3.53). The tool ran as the dom0 user. Each run started a real unnamed disposable. The disposables fetched over plain HTTP from a server qube with `--allow-http`, because the test qubes have no internet access.
- The compromised disposable: a disposable template whose `curl` wrapper runs the real `curl` and then writes `planted-extra.txt` next to the download.
- Stock (`main`, `1cb87db`): "SHA-256 verified in dom0", "received 2 file(s), 79 bytes", exit 0, and the output directory holds `artifact.txt` and `planted-extra.txt`.
- This branch: "REJECTED: unexpected archive entry in --file mode: planted-extra.txt", exit 1, and the output directory stays empty.
- This branch with the fix reverted: the same result as stock.
- Normal use with this branch and a clean disposable: a `--sha256` download is verified and writes 1 file; a `--git` clone and an auto-detected clone of the same repository both write `README.md` and `src/main.c`; no disposable is left after the runs.
- The repository's suite, `tests/run-tests.sh`: 28 of 28 pass on this branch. The test commit on `main` and this branch with the fix reverted each fail the same two new cases, `download-extra` and `download-renamed`. The fix commit alone passes the 25 existing cases.
- Not tested: public HTTPS remotes (no internet access in the test qubes), and disposable templates other than Fedora 44.
- Proof page with the full logs, the scripts and the suite runs: PROOF_URL

## Decisive lines (for plain folds, quoted from the proof page's run.log; qube names there are role names)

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

## References

- Fixes #1 (our issue in this repository; the same `[sec:low]` tag).
- No maintainer comment or review on the PR or the issue so far.
