# EXP-U11-ver-xenvif-gso-rx-rfc: held (Proton sending limit)

Judged by JQ11-U11 and ready to send, but the single send attempt at 16:42Z failed with Proton SMTP
`554 5.0.0 [2011] Sending limit has been reached`. Nothing went out (Sent folder search empty). hydroxide was
restored right away (`RESTORED ... under watcher`, `SMTP_1025_CLOSED`).

Retry: `items/JQ11-U11-xenvif-gso-rx-rfc-retry.json` (`not_before` 2026-12-12T21:00:00Z), kit in
`/srv/qubes-lab/runs/completion-20261212/JQ11-U11/` (`send-xenvif.patch`, `send.sh`).

## Review result
- No `Signed-off-by:` anywhere; the note below `---` says it is an anonymous RFC, asks a maintainer to adopt it,
  discloses AI assistance, and states the scope honestly (extracted-code gcc ASan/UBSan release + DBG=1 and
  mingw-w64 builds; not run as a loaded xenvif.sys in Windows). Before/after lines and the `1b25437` proof link
  are there.
- Patch applies cleanly to upstream xenvif master `c042e3b5beb1` (`git apply --check`).
- Recipients: win-pv-devel plus Owen Smith (committer of every 2026 commit), Tu Dinh and Césaire Mounah (most
  active 2026 authors). No known bounces. No security@: opt-in backend-to-guest robustness bug, no claim made.

## What I changed
Commit message only (code identical to the tested patch): added two sentences explaining the two hunks a
maintainer would otherwise ask about, i.e. the ASSERTs on header offsets are replaced by the runtime check so
checked builds drop such packets, and the MSS decision now uses the TCP payload length rather than
`Payload.Length` when the frame has trailing bytes past the IP length.
