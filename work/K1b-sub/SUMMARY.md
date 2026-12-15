# K1b-sub: five community PRs opened (12 Dec 2026)

All bases re-checked live (unchanged; no duplicate PR/issue). Proofs published from staging copies in `stage/` (originals untouched). One signed commit each (C639016166787AC6, GitHub "verified"), folds balanced, links 200.

| Kit | PR | Proof |
|---|---|---|
| shared-folders | https://github.com/Rudd-O/qubes-shared-folders/pull/29 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0908b759ca2b6d13f5892ef5b3c8a5281f7805a1/proofs/Rudd-O__qubes-shared-folders__symlink-escape/README.md |
| shaker-git | https://github.com/unman/shaker/pull/36 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/792630e9e6395b8177d225c928aeb55a3bad7ca4/proofs/unman__shaker__git-repo-argument/README.md |
| shaker-gh-key | https://github.com/unman/shaker/pull/37 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0b44445409c57751f380ec0a5dd11177873c169b/proofs/unman__shaker__gh-signing-key/README.md |
| v4l2loopback | https://github.com/v4l2loopback/v4l2loopback/pull/685 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99d80af9ed6bee6c53392cba0166887ea087af4a/proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md |
| qubes-pass | https://github.com/Rudd-O/qubes-pass/pull/16 | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/077e869b203604d19652dba6cbcdbd6f19a3a034/proofs/Rudd-O__qubes-pass__passread-exit-status/README.md |

v4l2loopback proof: media, events.log, guest-G log and duplicate logs/poc.c left out; "Boot G" paragraph removed.

## Side bug: shaker git-qrexec on bash
Reproduced in containers (`sidebug/t.sh`, `run.sh`, `result.log`): git-qrexec's logging line with `wc -c` standing in for qrexec-client-vm, 20000 lines on stdin, 10 runs per shell.
dash (Debian 12 /bin/sh): 10/10 runs got every byte. bash 5.2.15, 5.2.37, 5.3.0, 5.3.9 (also with --posix): the background `exec cat` takes part of stdin in most runs (foreground got 11..65547 of 108905 bytes).
Verdict: real, but not specific to bash 5.3.9 or Fedora 44. Any client whose /bin/sh is bash (every Fedora) loses part of git's stream to the logging pipeline, so clone/push hangs. POSIX says an async list gets /dev/null as stdin when job control is off; dash does that, bash doesn't for this pipeline. The SUMMARY claim "bash 5.2 doesn't do this" is wrong. Not filed.
