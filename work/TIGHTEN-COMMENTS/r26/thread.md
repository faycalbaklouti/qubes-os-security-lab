# Thread https://github.com/mirage/mirage-qubes/pull/84 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "Fix read_line, clipboard decoding, 64-byte QubesDB paths and negative body sizes [bug:low]" by faycalbaklouti, open, created 2026-12-11T21:16:33Z, last update 2026-12-13T15:24:57Z. Labels: none.

## Opening text by faycalbaklouti

Three parsing bugs from #83, each fixed in its own small commit, plus one length check where all messages are read.

`Flow.read_line` returns the first line, then `""` forever. It leaves the `'\n'` at the start of `stdin_buf`, so every later call finds it at index 0. Now the newline is dropped with the line.

Every clipboard message from dom0 is rejected (`Got invalid CLIPBOARD_DATA msg from dom0`). gui-daemon sends the clipboard bytes right after the message header, with `untrusted_len` set to the data length. There is no inner `window_id`/`len` struct (see the `MSG_CLIPBOARD_DATA` paste code in qubes-gui-daemon's `gui-daemon/xside.c`), so the decoder now returns the body as is. The same commit logs only the length, at debug level, instead of a hexdump of the clipboard contents at warning level.

`DB.recv` raises `Not_found` for a path that fills all 64 bytes of the header, because there is no NUL to find. Now the whole field is used. qubesdb-daemon NUL-terminates the paths it sends, so only a malformed message hits this.

`Msg_chan.recv` passes a negative body size (a length field of 2^31 or more) to `String.sub`, which raises `Invalid_argument`. One check there covers QubesDB, GUI and qrexec, since they all read through it. It raises `Failure`, like the vchan read errors in the same function. If you'd rather close the connection and return `Eof` there, as `RExec` does for unknown message types since #45, I can change it.

Upper bounds on message sizes, `start_connection` error handling and checks on dom0-only messages are not in this PR. They are the open questions in #85, so this closes #83.

### Tested

On bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-db-dom0-4.3.3`, `qubes-core-qrexec-dom0-4.3.15`). A small test unikernel built against `main` and against this branch talks `Qubes.DB`, `Qubes.GUI` and `Qubes.RExec` over real Xen vchan to a throwaway Fedora 44 qube that plays dom0's side (`libvchan` from Python).

| Test | `main` | this branch |
|---|---|---|
| `Flow.read_line` on `alpha\nbeta\n` plus a 60,000-byte line split across chunks | `"alpha"`, then `""` until the test gives up | `"alpha"`, `"beta"`, the 60,000-byte line, then EOF |
| `MSG_CLIPBOARD_DATA` in gui-daemon's format | `Got invalid CLIPBOARD_DATA msg from dom0` | `Clipboard_data: "hello-qubes-clipboard"` |
| QubesDB entry with a 64-byte path, no NUL | `Not_found` | key synced, later writes ACKed |
| negative length field (-1 for QubesDB and qrexec, -5 for GUI) | `Invalid_argument("String.sub / Bytes.sub")` | `Failure("Msg_chan: invalid body size -1")` (and `-5`) |

`qubes-mirage-firewall` 1c582c8 built against this branch runs as a ProxyVM like the `main` build: QubesDB rules sync, dom0's `qubes.SetDateTime` call works (it reads through `Flow.read_line`), and the client's ping, DNS, UDP and HTTP work.

Large positive lengths (100,000 bytes, 20 MiB) behave as on `main`; this branch doesn't add upper bounds. After a bad qrexec length, the test peer's follow-up ping on a new vchan sometimes fails with `libvchan_write returned -1`, on both builds (the record has both runs of the 100,000-byte case). Full record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

[[FOLD: Before: main 9196ab9 (QubesDB, GUI and qrexec cases) | 15254 chars, 233 lines]]

[[FOLD: After: this branch bd97c03 (QubesDB, GUI and qrexec cases) | 14866 chars, 220 lines]]

[[FOLD: Regression: qubes-mirage-firewall 1c582c8 as ProxyVM, built against main and against this branch | 1727 chars, 35 lines]]

Written with AI assistance.


## comment 7674964247 by faycalbaklouti (ours), 2026-12-13T15:24:57Z

I cut this PR down to four small commits: the `read_line` fix, raw clipboard decoding, 64-byte QubesDB paths, and one `size < 0` check in `Msg_chan.recv` instead of a check in each of the three framings. The size caps, `start_connection` error handling and dom0-message checks are out; I asked about them in #85.

Retested over real vchan on bare-metal Qubes OS 4.3.2, `main` against this branch: `read_line` returns every line instead of `""` after the first, a clipboard message in gui-daemon's format decodes, a 64-byte QubesDB path no longer raises `Not_found`, and a length of -1 gives a clear `Failure` instead of `Invalid_argument`. `qubes-mirage-firewall` built against the branch works as a ProxyVM as before. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

Written with AI assistance.

