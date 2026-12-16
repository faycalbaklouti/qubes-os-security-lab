Title: read_line returns empty lines after the first, dom0 clipboard pastes are rejected, and two malformed messages raise

I found four bugs while testing a unikernel against `main` (9196ab92). The first two hit normal use. The other two need a malformed message, so I think they are low priority.

1. `Flow.read_line` returns the first line, then `""` on every later call. It leaves the `'\n'` at the start of its buffer. A single read, as in `qubes.SetDateTime`, works, so this only hits callers that read more than one line.
2. The GUI module rejects every `MSG_CLIPBOARD_DATA` from dom0 and logs `Got invalid CLIPBOARD_DATA msg from dom0`. gui-daemon sends the clipboard bytes right after the message header (`gui-daemon/xside.c` in qubes-gui-daemon), but the decoder expects an extra inner header. Every paste from dom0 into a unikernel using the GUI protocol is lost.
3. The QubesDB client raises `Not_found` on an entry whose path fills all 64 bytes of the header with no NUL. qubesdb-daemon NUL-terminates paths, so only a malformed message hits this.
4. A length field that decodes as negative makes `Msg_chan.recv` call `String.sub` with a negative size, which raises `Invalid_argument("String.sub / Bytes.sub")`. QubesDB, GUI and qrexec share this path: https://github.com/mirage/mirage-qubes/blob/9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15/lib/msg_chan.ml

I don't think 3 and 4 are security issues. The QubesDB and GUI peers are dom0 or the GUI domain, and on a qrexec data vchan a bad length ends the connection or the unikernel, with no memory corruption. There is no workaround.

I have a proposed fix in #84: three small fixes plus one length check. Size limits, error handling in `start_connection` and checks on dom0-only messages are open questions I put in #85.

<details><summary><strong>Testing and verification</strong></summary>

I built a test unikernel against `main` at 9196ab92 and ran it on bare-metal Qubes OS 4.3.2, talking over real Xen vchan to a qube playing the other side. On `main`, `read_line` returned `alpha` and then `""` on every later call, the clipboard paste logged `Got invalid CLIPBOARD_DATA msg from dom0`, the 64-byte path raised `Not_found`, and a negative length raised `Invalid_argument("String.sub / Bytes.sub")` on QubesDB, GUI and qrexec. With #84 applied, `read_line` returned `alpha`, `beta` and a 60,000-byte line, the paste decoded, the 64-byte key synced, and the negative lengths raised a clear `Failure` instead. I also checked qubes-mirage-firewall built against each side: rules sync from QubesDB, `qubes.SetDateTime` from dom0, and ping, DNS and HTTP from a client all work. I didn't test oversized lengths beyond what `main` does, since #84 adds no upper bounds. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

</details>

Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
