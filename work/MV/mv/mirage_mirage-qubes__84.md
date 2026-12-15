# mirage/mirage-qubes#84 (frame bounds, read_line, clipboard, QubesDB path, qrexec checks) — maintainer-view pre-review

Base read: `main@9196ab92` (last commit by Pierre Alain / palainp, so rule 7e applies: issue first, small steps).
Files: `lib/msg_chan.ml` (the one framed reader shared by RExec, GUI and DB via `Msg_chan.Make(Framing)`),
`lib/formats.ml` (three `Framing.body_size_from_header`), `lib/rExec.ml` (`Flow.read_line`, `with_flow`,
`exec`, `start_connection`, `listen`), `lib/gUI.ml`, `lib/dB.ml`. Cross-checked the clipboard wire format
against `qubes-gui-daemon/gui-daemon/xside.c` (secure paste: header with `untrusted_len = len`, then the raw
bytes; no inner struct). PR head `96213ff1` (1 commit, ~150 changed lines, seven fixes). No review yet.

## Verdict: rework (split into a small functional-bug PR and a small robustness step; drop the rest or ask first)

## Reasoning

This is the PR that most matches palainp's description: one commit, seven separate fixes, several of them
defensive checks against dom0 (a trusted peer), a restructured `start_connection`, a removed helper
(`port_of_int`), a new reply path in `exec`, and a new line-length policy in `read_line`. A maintainer has to
evaluate each piece separately and then carry all of it. Sorted by what a maintainer would want:

### Clear functional bugs, tiny fixes (send these first, one small PR)

1. `Flow.read_line` keeps the `'\n'` in `stdin_buf`, so every call after the first returns `""` forever. Fix is
   one line: `flow.stdin_buf <- String.sub buf (i + 1) (String.length buf - i - 1)`. The PR also renames the
   variable and adds a max-line-length failure; the length cap is a new policy, leave it out (callers are
   service handlers; most get their input from dom0 or a policy-allowed caller).
2. `decode_CLIPBOARD_DATA` rejects every real clipboard message: gui-daemon sends raw bytes after the header,
   there is no inner `window_id/len` struct. Fix: return `Clipboard_data buf`. The PR also changes the
   `Log.warn` hexdump of clipboard contents to `Log.debug` with a length only; that one is worth keeping (it
   stops logging clipboard contents), and should be mentioned in one sentence.
3. `DB.recv`: a 64-byte path without NUL raises `Not_found`. One line with `String.index_opt`.

These three are each 1-3 lines, need no new helpers, and are easy to accept.

### Malformed lengths: handle once at the shared entry point

The PR adds an `Int32` range check plus `failwith` in each of the three `Framing.body_size_from_header`
functions, and also a negative-size check in `Msg_chan.read_exactly`. Every framed read goes through
`Msg_chan.Make(F).recv`, so the crash (`Invalid_argument` from `String.sub` on a negative size) is fixed by one
check there; the three per-protocol copies are duplicates. Sketch:

```diff
   let recv t =
     Lwt_mutex.with_lock t.read_lock (fun () ->
       read_exactly t F.header_size >>!= fun hdr ->
-      read_exactly t (F.body_size_from_header hdr) >>!= fun body ->
+      let size = F.body_size_from_header hdr in
+      if size < 0 then fail (Failure (Printf.sprintf "Msg_chan: invalid body size %d" size))
+      else
+      read_exactly t size >>!= fun body ->
       return (`Ok (hdr, body))
     )
```

Upper bounds are a separate question. For QubesDB and GUI the peer is dom0 (or the GUI domain): a huge length
from them is not an attack under the Qubes threat model, and the chosen caps (64 KiB DB, 16 MiB GUI,
64 KiB+1024 qrexec) are guesses the maintainer would have to own. The only untrusted framed peer is the qrexec
data vchan to another qube. If a cap is wanted, it belongs in `Qrexec.Framing` only (max data chunk), or as an
`F.max_body_size` in the `FRAMING` signature checked in `recv`. Ask before adding either.

### Qrexec connection setup errors

- `start_connection` runs under `Lwt.async`, so any exception (short `MSG_HELLO`, unsupported version from the
  remote qube, vchan setup failure) reaches `Lwt.async_exception_hook` and, by default, ends the unikernel. The
  PR wraps it in `Lwt.try_bind` exactly like the existing `with_flow` does for the server side. That is the
  right general fix and it already covers the short-hello case, so the separate
  `if String.length resp < sizeof_peer_info` check in `recv_hello` becomes redundant (it turns one exception
  into another). Keep the `try_bind` (it mirrors `with_flow`), drop the extra hello check, and keep the
  `fail_client` extraction only because both branches need it.
- `exec`: the short-`exec_params` check and the new invalid-port path that sends `Connection_terminated` handle
  messages that only dom0's qrexec-daemon sends. Low value, new behaviour, and it removes `port_of_int`. Leave
  out, or ask.
- `Client_flow.next_msg` short `DATA_EXIT_CODE` (sent by the service qube the unikernel called, so not
  trusted like dom0): the exception propagates to the application's `read`, not to
  an async hook. Changing it to `Eof` with a log is a behaviour choice; ask, or leave out.

### What the maintainer would rather have

1. Comment on #83 first (short): list the three functional bugs with one-line fixes, and ask about the
   robustness items (single negative-size check in `Msg_chan.recv`, `try_bind` in `start_connection`, any caps).
2. Then replace #84 with (or force-update it to) the three functional fixes as three small commits. A second
   small PR for `Msg_chan.recv` + `start_connection` after he answers.
3. Re-test only what changed (read_line, clipboard, DB path on the live unikernel; the existing traces already
   cover them) and shrink the body to match.

No push or comment until palainp has had time; this is analysis only.

## Questions for the maintainer

1. OK to split #84 into the three functional fixes (read_line, clipboard decode, 64-byte QubesDB path) first,
   and handle the robustness items separately?
2. For malformed lengths: is one `size < 0` check in `Msg_chan.recv` enough for you, or do you also want an
   upper bound, and if so only for the qrexec data channel (via `Qrexec.Framing`) or for all three protocols
   (via a `max_body_size` in `FRAMING`)?
3. `start_connection` exceptions currently reach `Lwt.async_exception_hook`: do you want them caught there with
   `Lwt.try_bind`, the same way `with_flow` already does?
4. `exec_params` length/port come only from dom0's qrexec-daemon: leave them unchecked as trusted, or add
   checks? And a short `DATA_EXIT_CODE` from the called service qube: leave the exception to the caller of
   `Client_flow.read`, or turn it into `Eof` with a log?
