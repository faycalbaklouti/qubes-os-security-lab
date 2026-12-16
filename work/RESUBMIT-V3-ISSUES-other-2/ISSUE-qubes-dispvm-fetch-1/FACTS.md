# Facts for arkenoi/qubes-dispvm-fetch#1 (rewrite of our own open issue)

Title (as it should read): qubes-dispvm-fetch --sha256 writes extra files from the disposable into dom0 next to the verified file [sec:low]

Repository form: a one-file dom0 tool; the repository has no issue template and no issues by other people yet. Write plain paragraphs like the examples; no headings needed.

## Security grounds (first lines)

- Attacker: a compromised disposable (the one the tool starts to download the file, for example compromised by what it downloads). It writes the tar stream the tool reads in dom0.
- Boundary: disposable to dom0. The README promises the tool brings the file into dom0 "without letting the disposable write anything else in dom0".
- Precondition and how common: the user runs `qubes-dispvm-fetch --sha256 <hex> <url>` (or `--file`). The extra files land in the new output directory under `~/QubesIncoming/dispvm-fetch/` with mode 0644; nothing runs them. So the priority is low.
- Shown: on bare-metal Qubes OS 4.3.2, stock `1cb87db` printed `SHA-256 verified in dom0` and `received 2 file(s)`, exit code 0, and wrote `planted-extra.txt` next to the verified `artifact.txt` in dom0.

## Details

- What the user sees: the tool reports a verified download, but the output directory also holds files the disposable added.
- Cause: in `--file` mode, `receive()` accepts every regular file in the stream, and only the requested file's hash is checked. https://github.com/arkenoi/qubes-dispvm-fetch/blob/1cb87db8c9d99a9aa984a6075c7d78198fe61e3a/qubes-dispvm-fetch#L132-L141
- Also (harness only, outside dom0): plain `--file` without `--sha256` keeps extra files the same way.
- Steps: run `qubes-dispvm-fetch --sha256 <hex> <url>` in dom0 with a disposable that adds a second file to the tar stream it sends back. Any code running in the disposable can do that, since the disposable writes the stream. (My test used a throwaway disposable template set up to add `planted-extra.txt`.)
- Expected: only the requested file is written, or the transfer is rejected.
- Actual (observed): both files are written and the tool reports success.
- Workaround: until it's fixed, check that the output directory holds only the requested file before using it.
- Affected: current main, `1cb87db8` (20 Nov 2026).
- Fix: our open PR #2. In `--file` mode it rejects the transfer when the stream holds anything but the requested file, so nothing is written; normal `--file --sha256` downloads and `--git` clones still work (tested on the same dom0).
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-dispvm-fetch__2/README.md

## Decisive lines for one fold (verbatim from the proof page's trace files, except that the two `find -ls` lines lose their leading inode and block columns)

stock `1cb87db`, `--file --sha256` from the compromised disposable:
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

## Ending

Last line: `Written with AI assistance: AI models found the bug, ran the test in a Qubes OS 4.3.2 dom0 and wrote this text; no person re-ran the steps by hand.`

## Leave out

The long 39-row harness table (outside dom0), the `looks_like_html` side note, test counts, hashes of the script, lab qube names.
