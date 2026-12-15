# qubes-app-linux-pdf-converter: remaining tracker commits DO_NOT_SEND

Upstream main 7ea66b6 (v2.2.2). The frontiers series still applies; the saturation/s6 patch no longer
applies as a whole (client.py/server.py moved on) but every piece was checked against main by reading.
Two pieces were split out into their own kits and are proposed for submission:
`kits/pdf-converter-archive-exdev` (s6) and `kits/pdf-converter-pages-metadata` (frontiers 5/5).

## Can a malicious disposable or PDF affect the client beyond the design?
No. By design the disposable sees the whole document and, for `--password`, the password; it returns
pixels (or raw video frames) that the client re-encodes. The worst it can do is return wrong pixels or
fail the job. Nothing below changes that.

| Tracker commit | What it changes | Verdict |
|---|---|---|
| frontiers 1/5 refuse VIDEO output for password-protected files | a lying disposable can answer a PDF job with a `VIDEO` header, so the output is an unencrypted `.trusted.ogv` instead of a re-encrypted PDF | DO_NOT_SEND: needs a compromised disposable, which already has the plaintext and the password (and network, in the default disposable template); an honest server never sends VIDEO for a PDF |
| frontiers 2/5 reject passwords with line breaks | CR/LF in the user's own password breaks the one-line protocol | DO_NOT_SEND: user's own input; CLI only (zenity can't enter a newline); the job just fails |
| frontiers 3/5 cancel both setup tasks on any failure | leftover task after a failed job | DO_NOT_SEND: no user-visible effect shown |
| frontiers 4/5 server cancels the task, not the BatchEntry | error path raises AttributeError in the disposable | DO_NOT_SEND: the job fails either way, inside the disposable |
| frontiers 5/5 "Pages:" parsing | benign PDF with "Pages:" in metadata can't be converted | SPLIT OUT -> kits/pdf-converter-pages-metadata (minimal 1-line version) |
| s6 `_archive()` EXDEV | conversion from USB drive/tmpfs reported as failed, original not archived | SPLIT OUT -> kits/pdf-converter-archive-exdev |
| s6 NUL bytes in passwords, LimitOverrunError in recvline, CLIENT_VM_CMD idempotent | user input / overlong line from a (malicious) disposable / repeated run() only in tests | DO_NOT_SEND: no boundary; a malicious disposable can already fail the job |
| s6 server `gm identify` exit status, cancel both tasks | robustness inside the disposable | DO_NOT_SEND |
| s6 qvm-convert-pdf.gnome `mktemp -u` FIFO, OCR args word splitting, `--` before paths | single-user qube; OCR args come from the user's own config | DO_NOT_SEND: same-qube, no demonstrated failure with real file names (`--` matters only for names starting with `-`, which Nautilus passes as absolute paths) |

Proposed tracker note: "pdf-converter: two functional bugs sent upstream (archive across filesystems,
'Pages:' in metadata). The other commits are hardening against a compromised disposable, which already
holds the document and password by design, or robustness without user-visible effect; not sent."
