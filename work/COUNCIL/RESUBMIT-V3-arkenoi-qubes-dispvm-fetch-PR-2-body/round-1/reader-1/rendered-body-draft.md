A compromised disposable fetching the URL controls the tar stream it sends back to dom0. During a `--file` download it can add files to the output directory under `~/QubesIncoming/dispvm-fetch/`. On Qubes OS 4.3.2 the stock tool printed "SHA-256 verified in dom0" and wrote `planted-extra.txt` next to the requested `artifact.txt`. `receive()` doesn't check entry names against the requested filename. With `--sha256`, dom0 hashes only the requested file.

In `--file` mode, `receive()` now rejects the whole transfer if any entry name differs from the requested filename. On rejection, the tool deletes the staging directory, so even earlier entries never reach the output directory.  Checking the name also catches a single renamed file, which counting files would miss.  

I tagged this low because the extra files stay in the new output directory with mode 0644 and the tool never runs them.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes #1

Written with AI assistance: AI models found the bug, wrote the patch, the tests and this text, and ran the tests on Qubes OS 4.3.2, without a manual re-run.
