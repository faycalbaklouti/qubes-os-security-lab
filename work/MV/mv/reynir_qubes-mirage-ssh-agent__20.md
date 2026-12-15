# reynir/qubes-mirage-ssh-agent#20 (Qubes 4.1+ service name, frame bound) — maintainer-view pre-review

Base read: `master@d25eb2a7`, `unikernel.ml` (handler + Angstrom loop), `config.ml` (`ssh-agent >= 0.4.0`,
`angstrom`). Library: `reynir/ocaml-ssh-agent` `src/parse.ml` (`ssh_agentc_message`:
`BE.any_int32 >>= fun msg_len -> parse_lift (take32 msg_len) ...`). reynir maintains both repositories.
PR head `8fda120b` (1 commit). No review yet.

## Verdict: simplify (prefix fix as a one-liner; move the frame bound to the parser library or make it a byte count)

## Reasoning

### The real user-facing bug: `Wrong prefix` on Qubes 4.1+

The agent does not work at all on current Qubes, which is the main value of this PR. The PR replaces the
prefix with a list of two prefixes and `List.exists ... String.starts_with`. Smaller and more general:

```diff
-let prefix = "QUBESRPC qubes.SshAgent "
+let prefix = "QUBESRPC qubes.SshAgent"
 ...
-  let prefix' = String.sub command 0 (String.length prefix) in
-  if prefix <> prefix'
+  if not (String.starts_with ~prefix command)
```

This accepts both `qubes.SshAgent+<arg>` and the old `qubes.SshAgent <src>`, and it also removes the
`Invalid_argument` on a command shorter than the prefix, because `String.starts_with` never calls `String.sub`.
So the "short command" crash needs no code of its own. (It would also accept `qubes.SshAgentFoo`, but dom0 only
routes `qubes.SshAgent` here by policy; if the maintainer wants it tight, check the next char is `+` or `' '`.)
Leave the `Lwt.return 0 (* Ignore, I guess *)` as is; changing it to 1 is an unrelated behaviour change.

### Frame bound

The PR adds ~40 lines to the unikernel: `check_header_bounds`, `string_of_unconsumed`, and a `hdr_prefix`
string threaded through the loop that re-parses the first four bytes of every frame next to Angstrom. That
duplicates what the parser already does and is the issue-shaped code palainp described. Two better places:

1. In the library, where the length is parsed (fixes every user of `ssh-agent`, including the Unix one).
   OpenSSH caps agent messages at `AGENT_MAX_LEN` = 256 KiB:

   ```diff
    let ssh_agentc_message =
      ...
      BE.any_int32 >>= fun msg_len ->
   +  if msg_len < 1l || msg_len > 262144l then fail "ssh-agent message length out of range" else
      parse_lift (take32 msg_len)
   ```
   (the same in `ssh_agent_message` for responses). It also stops a length >= 2^31 from becoming a negative
   `take`.

2. If it must stay in the unikernel, count bytes instead of re-parsing headers: keep the number of bytes
   fed since the last `Done` and fail once it exceeds `max + 4`. About 8 changed lines:

   ```ocaml
   let rec loop pending state = match state with
     | Done (u, ...) -> ...; loop u.len state'          (* leftover bytes *)
     | Partial _ -> read >>= (function
        | `Ok input ->
          let pending = pending + Cstruct.length input in
          if pending > max_agent_msg_len + 4 then (Log.warn ...; Lwt.return 1)
          else loop pending (feed state input)
        | `Eof -> ...)
   ```

Priority: an over-long frame comes from a qube the user's qrexec policy already allows to use the agent; it
crashes the agent (keys lost until re-added). Real, but secondary to the 4.1+ breakage. The maintainer may
prefer to land the prefix fix alone first.

### What the maintainer would rather have

- This PR reduced to the prefix fix (2-3 lines), title and body about "agent broken on Qubes 4.1+". That alone
  fixes #19's main symptom and the short-command crash.
- The length bound proposed in `reynir/ocaml-ssh-agent` as an issue (or a 2-line PR there) after asking him,
  rather than carried in the unikernel.
- Re-test needed for the reduced patch: ssh-add/sign/delete on 4.3, plus the short command.

## Questions for the maintainer

1. OK to fix the service-name check with a plain `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, or do
   you want the `+`/space separator checked explicitly?
2. Where do you want the message-length cap: in `ocaml-ssh-agent`'s parser (`ssh_agentc_message`, like
   OpenSSH's `AGENT_MAX_LEN` of 256 KiB) or in the unikernel?
3. Should the prefix fix go in on its own first?
