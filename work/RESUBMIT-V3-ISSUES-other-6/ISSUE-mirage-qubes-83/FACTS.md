# FACTS: mirage/mirage-qubes#83 (bug:low)

- Lead (plain words, no identifiers): a unikernel that reads several lines from a qrexec stream gets the first line and then empty lines forever; clipboard pastes from dom0 into a GUI unikernel are all rejected; two malformed messages raise an exception instead of being refused.
- Bug 1: `Flow.read_line` returns the first line, then `""` on every later call, because it leaves the `'\n'` at the start of its buffer. Hits any caller that reads more than one line; a single read, as in `qubes.SetDateTime`, works.
- Bug 2: the GUI module rejects every `MSG_CLIPBOARD_DATA` from dom0 and logs `Got invalid CLIPBOARD_DATA msg from dom0`: gui-daemon sends the clipboard bytes right after the message header, but the decoder expects an extra inner header. Hits every paste from dom0 into a unikernel using the GUI protocol.
- Bug 3: the QubesDB client raises `Not_found` on an entry whose path fills all 64 bytes of the header with no NUL. qubesdb-daemon NUL-terminates paths, so only a malformed message hits it.
- Bug 4: a length field that decodes as negative makes `Msg_chan.recv` call `String.sub` with a negative size, which raises `Invalid_argument("String.sub / Bytes.sub")`; this path is shared by QubesDB, GUI and qrexec. Only a malformed message hits it.
- Not a security claim (bug:low): QubesDB and GUI peers are dom0 or the GUI domain; bug 4 on a qrexec data vchan ends a connection or the unikernel, no memory corruption.
- Proposed fix: our open PR #84 (three small fixes plus one length check). Say "proposed". The size limits, error handling in `start_connection` and checks on dom0-only messages are open questions in #85.
- Decisive lines (verbatim, raw/out/base/ of the proof folder, timestamps removed; test unikernel built against `main` at 9196ab92 on bare-metal Qubes OS 4.3.2, talking over real Xen vchan to a qube playing the other side):
  ```
  read_line #0 -> len=5 preview="alpha"
  read_line #1 -> len=0 preview=""
  read_line #5 -> len=0 preview=""
  Got invalid CLIPBOARD_DATA msg from dom0
  [MQ84-DB] failed: Not_found
  Fatal error: exception Invalid_argument("String.sub / Bytes.sub")
  [MQ84-GUI] failed: Invalid_argument("String.sub / Bytes.sub")
  read_line exn: Invalid_argument("String.sub / Bytes.sub")
  ```
  (lines are from rexec_readlines.txt, gui_clipboard.txt, db_nonul64.txt, db_neg.txt [QubesDB length -1], gui_neg.txt [GUI length -5], rexec_negframe.txt [qrexec length -1]; the read_line lines carry an "[INFO] [unikernel] [MQ84-REXEC]" prefix in the log)
- Cause pointer: gui-daemon's paste code in qubes-gui-daemon `gui-daemon/xside.c` (MSG_CLIPBOARD_DATA) for bug 2; the PR has the code permalinks. One permalink is enough: https://github.com/mirage/mirage-qubes/blob/9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15/lib/msg_chan.ml
- Workaround: none.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md
- Form: plain paragraphs and one numbered list, no headings, one plain <details> fold.
- Disclosure (last line, exactly): Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
