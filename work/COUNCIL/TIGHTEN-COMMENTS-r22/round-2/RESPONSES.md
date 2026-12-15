# Responses, round 2 (reply), TIGHTEN-COMMENTS-r22

Round 2: 3 valid critiques, 3 blocking points, all on the history sentence. Revision for round 3 written by Claude
Opus 5.5 (session fallback); round 3 runs with --author anthropic/claude-opus-5-5. `style-check`: 0 failures, 1
warning (S6 on the disclosure line).

## The history sentence (GPT B1, Gemini B1, Opus B1)
Accepted. My round-1 rewording ("The argument has been passed on to the target since Qubes 4.1 ... Before that, the
target got the bare service name") was wrong: as Opus shows, Qubes 4.0's policy code already passed `service+arg`.
What changed in 4.1 is what the posted comment said: a call without an argument arrives with `+`. The text now
says exactly that, and links both parts: "Calls without an argument have arrived this way since Qubes 4.1.
QubesOS/qubes-core-qrexec@8462c4c added the argument to the command, and at that commit the policy parser already
turned a missing argument into `+`." The parser link is `qrexec/policy/parser.py#L80-L98` at 8462c4c,
`parse_service_and_argument(rpcname, *, no_arg='+')`: "If no argument is given, `no_arg` is returned instead. By
default this returns `'+'`" (lines in reference-code.md). No claim about 4.0 is made.

## Other points
| Critic, point | Answer |
|---|---|
| Gemini N1, GPT N1, Opus N3 "has it in" | Accepted: the page title is the subject ("... in the qrexec documentation says:"), and the link goes to the section anchor #qubes-rpc-service-execution. |
| Gemini N2, GPT N2, Opus N2 file name as actor; the "no argument" condition; the line range | Accepted: "In the code, qrexec-daemon appends `+` to the service name when the call has no argument, and sends ..."; the anchor now runs to L1270, which includes the call that sends it. |
| Gemini N3, GPT N4, Opus N4 the correction frame; "the old form" | Accepted: "I overstated one point in the issue. The prefix check rejects calls from other qubes, not all calls. A raw `qrexec-client` call from dom0 can still send the form without `+`, ..." |
| Gemini N4, Opus N1 "You wrote that" | Accepted Opus's wording: "You agreed that the length check likely belongs in ocaml-ssh-agent." (his words: "As you mention in the PR that likely belongs to ocaml-ssh-agent"). GPT keeps the attribution; Gemini's "drop it" is not taken, two to one. |
| Gemini N5, Opus N5 disclosure | Accepted: "code analysis and text by Claude Opus 5.5 and Claude Fable 5.2, documentation reference found by Gemini 4 Neon", and the reviewers of all rounds. |
| GPT N3 name the policy fix | Accepted in the 8462c4c sentence. |
| GPT N5 | Kept. |
