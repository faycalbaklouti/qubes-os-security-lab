# FACTS: reynir/qubes-mirage-ssh-agent#19

Kind and tag: bug, [bug:mid] (kept). No security claim; no security-grounds paragraph.

Title (new): Agent refuses calls from qubes on Qubes OS 4.1+ [bug:mid]

What the user sees: on Qubes OS 4.1 and later, `ssh-add` in a client qube reports `communication with agent failed`, and the agent console logs `Wrong prefix`.
Scope sentence to put right before the list (round 1): calls from dom0 without the `+` still work (the old command form answered on master too).

Three problems (the issue keeps the list form):
Item 1, quoted by reynir on 14 Dec, MUST stay word for word including the "1. " marker:
1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls.
Item 2, quoted by reynir on 14 Dec, MUST stay word for word including the "2. " marker:
2. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations).
Item 3 (not quoted, may be rewritten): a short qrexec command such as `user:id` makes `String.sub` raise `Invalid_argument` (logged as `uncaught exception` by qubes.rexec). Do not say the agent dies: both exceptions show up as `WRN [qubes.rexec] uncaught exception` lines.
Item 2 evidence: with the old command form, a header announcing 40 MiB followed by 25 MiB of data made the agent run out of memory while buffering it (`uncaught exception: Out of memory`). Do NOT claim that keys were lost on master: not shown.

Context already on the thread (do not repeat): our comment of 14 Dec gives the qrexec documentation and code references for item 1, says the check rejects every call from a qube (a raw `qrexec-client` call from dom0 can still arrive without `+`), and asks whether the length check should move into ocaml-ssh-agent. reynir agreed the length limit makes sense (OpenSSH's limit, RFC 9987 has none).

Cause pointer: https://github.com/reynir/qubes-mirage-ssh-agent/blob/2ea4df8832ca93370d51ca3850411a7ce1d581e3/unikernel.ml#L18-L21 (`String.sub command 0 (String.length prefix)` compared with `"QUBESRPC qubes.SshAgent "`; unchanged on current master 2ea4df8 since the tested d25eb2a).

Observed (bare metal, Qubes OS 4.3.2, Xen 4.19.6, qubes-core-qrexec-dom0 4.3.15; unikernel as a PVH qube with 32 MB; Fedora 44 client with openssh-clients 10.2p1 using the repository's ssh-agent.socket and ssh-agent@.service). master d25eb2a vs the #20 branch:
| Test | master | #20 |
| `ssh-add` of an Ed25519 and an RSA key through `qubes.SshAgent+` | `communication with agent failed` | both added, listed by `ssh-add -l` |
| old command form, 40 MiB length header, then 25 MiB of data | `uncaught exception: Out of memory` | rejected on the header, keys still loaded |
| `user:id` | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, rc=255 | `Wrong prefix`, rc=0 |
| message of exactly 262,144 bytes / 262,145 bytes | accepted / accepted | accepted / rejected |

Decisive lines (one fold, verbatim from raw/run-all.log on the proof page):
```
master:
1_initial_ssh_add_l: rc=1 out='error fetching identities: communication with agent failed'
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpfx6n4zt8/id_ed25519": communication with agent failed'
WRN [qubes.rexec] uncaught exception: Out of memory
WRN [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
#20:
1_initial_ssh_add_l: rc=1 out='The agent has no identities.'
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmprxe2n9pe/id_ed25519 (e2e-ed25519)'
```
(The writer may instead fold the four-row table above; the full run logs are on the proof page.)

Expected: `ssh-add` works through `qubes.SshAgent+`; an oversized message is refused without losing keys; a short command is refused like any other wrong prefix.

Fix (say 'Proposed fix: #20'; don't restate the open ocaml-ssh-agent question): our PR #20 (https://github.com/reynir/qubes-mirage-ssh-agent/pull/20, "Fixes #19", open) changes the check to `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"` (accepts both forms, no `String.sub`) and rejects a message longer than 256 KiB (OpenSSH's `AGENT_MAX_LEN`) when its 4-byte header arrives.
Workaround: none in the agent; dom0 calls with the old form still work.
Affected: every Qubes release since 4.1 with master up to the current 2ea4df8.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

Disclosure facts: AI models found the bugs by code reading, built both unikernels, ran the bare-metal test and wrote this text; nobody re-ran the test by hand.
