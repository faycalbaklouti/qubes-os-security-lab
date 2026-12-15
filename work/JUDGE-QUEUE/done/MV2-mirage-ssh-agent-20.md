# MV2-mirage-ssh-agent-20: done (judge JQ-MV2, 2026-12-13T15:27Z)

## Posted
- https://github.com/reynir/qubes-mirage-ssh-agent/pull/20: force-pushed to `faycalbaklouti/qubes-mirage-ssh-agent` branch `fix/qubes41-service-and-frame-bounds` (lease on the old head 8fda120b). New head `af8e68bf2369cf660a5c8c6a0e32dc7abe6a0d97` (GitHub-verified "valid", signed with C639016166787AC6, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, author date 2026-12-12T14:28:23Z kept). Tree, message and author identical to MV2's tested 4ca0c4de; parent is master d25eb2a7.
- Title kept: "Accept Qubes 4.1+ service format and bound SSH-agent frames [bug:mid]" (still accurate, so no rename).
- Body edited in place: 14194 characters, last line "Written with AI assistance.", folds balanced.
- Reply (posted once): https://github.com/reynir/qubes-mirage-ssh-agent/pull/20#issuecomment-7674977406

## Gates
1. Live state: no comment or review on #20 ever; master unchanged since 2022; only palainp's open #18 ("update to newer mirage", 4 Nov) touches the same file. No forum or Matrix steer about it. Pass.
2. Maintainer view: `String.starts_with` on "QUBESRPC qubes.SshAgent" accepts both the 4.0 and 4.1+ forms and removes the `String.sub` crash with no extra code; the 4-line Angstrom wrapper rejects lengths outside 1..262144 (OpenSSH AGENT_MAX_LEN) at the header; the wrong-prefix exit code stays 0 as on master. `git merge-tree` shows a textual conflict with #18 (neighbouring lines in unikernel.ml), now named in the body with a rebase offer. Pass.
3. Proof: live bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off), master and branch built with the same pinned toolchain (master reproduces 55e9580e, the pre-patch arm); the master failures were first reproduced by a different lane (earlier record proofs/reynir__qubes-mirage-ssh-agent__20/README.md); must-keep-working behaviour checked (ssh-add, sign, remove over qubes.SshAgent+, old command form, keys kept after a rejected message, a 262,144-byte message still accepted). Permalink https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md resolves. Pass.
4. Title: `[bug:mid]` confirmed (the agent refuses every request on Qubes 4.1+; the OOM needs a qube the policy already allows; availability only). Pass.

## What I changed in MV2's drafts and why
- Added "It conflicts with #18 on neighbouring lines of `unikernel.ml`. If you merge #18 first, I'll rebase this on it." (merge-tree confirmed the conflict).
- Restored "Written with AI assistance." as the last body line.
- Kept the existing title instead of MV2's new one (the existing one isn't wrong; less churn).
- Reply: "Qubes 4.3" -> "Qubes OS 4.3.2"; otherwise as drafted.

## Reply text (verbatim)
I made this smaller. The prefix check is now a single `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, which also removes the short-command crash without code of its own. The 40-line header re-parser is replaced by a 4-line wrapper that rejects a message longer than 256 KiB (OpenSSH's limit) when its length header arrives. The unrelated change of the "wrong prefix" exit code from 0 to 1 is reverted.

Retested on bare-metal Qubes OS 4.3.2: `ssh-add`, signing and `ssh-add -d` work through `qubes.SshAgent+`, a 262,144-byte message is accepted and a 262,145-byte one is rejected, and a 40 MiB header no longer runs the agent out of memory. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

Would you rather have the length check in ocaml-ssh-agent's parser (`ssh_agentc_message`, where the length is read)? That would cover every user of the library, and I can send it there instead.

Written with AI assistance.

## Follow-up
- If reynir answers the ocaml-ssh-agent question with "move it", the check goes to ocaml-ssh-agent's parser as a separate PR there. Wait at least a day after his reply (rule 7e).
