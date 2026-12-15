# REYNIR-19-REPLY: summary (14 Dec 2026)

## The answer in one sentence

No Qubes documentation page states it, but the qrexec code does: since Qubes 4.1 a call without an argument reaches
the target as `QUBESRPC qubes.SshAgent+ <source>` (qrexec-daemon appends the `+`, qubes-core-qrexec `8462c4c`), and the
issue's "rejects all calls" was too broad, because a raw `qrexec-client` call from dom0 can still send the old form; it
rejects every call from a qube.

## Claim check (point 1 of #19)

- Right: the format. The daemon appends `+` when there is no argument
  (`daemon/qrexec-daemon.c:1227-1231`, `1262-1266` at `af10573`); the change came with commit `8462c4cb` (Marek,
  2019-08-19), first in R4.1.0 (dev tag v4.1.0 from June 2019 still lacks it). mirage-qubes passes the command
  unchanged (`lib/rExec.ml:278-299` at v2.1.0). Seen live on Qubes OS 4.3.2 today, including `+foo` for an explicit
  argument.
- Imprecise: "rejects all calls". qubesd's own calls and raw `qrexec-client` calls from dom0 can send the old form
  (`qubesvm.py:2323`); `qvm-run --service` adds the `+` only since R4.3.0 (core-admin-client `f3307e1`). The reply
  corrects it in one sentence.
- Docs: `qrexec.rst:205-213` covers only `+ARGUMENT`; `qrexec-internals.rst:281` still shows the old
  `QUBESRPC qubes.Service domX`. So the reply says there is no doc page and cites the code.
- Every sentence of `reply.md` is mapped to evidence in `REFERENCES.md` (file:line at upstream commits, doc URLs, live
  console lines); all 23 URLs returned 200.

## Files (this lane dir)

| File | What |
|---|---|
| `reply.md` | planned comment on #19 (4 short paragraphs, ends with "Written with AI assistance.") |
| `REFERENCES.md` | each reply sentence with its references |
| `rebase/REYNIR-20-rebase.bundle` | complete bundle, ref `fix/qubes41-service-and-frame-bounds-rebased` -> `0e084a3`, sha256 `1cc8dca30e7061e5c1e4f59af9c246c703e56789cd0b1d621004745c7cca85a7` |
| `rebase/push.md` | pre-push checks, exact sign and push commands (dry-run checked), retitle, body |
| `rebase/pr-body.md` | new #20 body (current state, before/after table, verbatim traces folded); `PROOF_PERMALINK` must be replaced after publishing |
| `rebase/test-log.txt` | build commands and results plus the full end-to-end output |
| `rebase/0001-*.patch`, `rebase/range-diff-vs-af8e68b.txt` | the commit, and its difference to the current PR head |
| `proof-for-publish/reynir__qubes-mirage-ssh-agent__20-rebase/` | proof folder for the judge to publish (README, scripts, logs, consoles, build logs, lockfile) |

## Queue items

- `JUDGE-QUEUE/items/REYNIR-19-reply.json`: kind `comment`, target reynir/qubes-mirage-ssh-agent#19, planned `reply.md`,
  no `not_before`. Post first.
- `JUDGE-QUEUE/items/REYNIR-20-rebase.json`: kind `pr-revision`, target reynir/qubes-mirage-ssh-agent#20,
  `not_before` 2026-12-15T08:33:00Z, bundle + push.md + pr-body.md + test-log.txt.

## Rebase result

- #20 conflicted with master because #18 (merged 2026-12-14T08:17:42Z) changed the neighbouring `Flow.write` line.
- New commit `0e084a3` on master `2ea4df8`: only the prefix fix (`unikernel.ml` +2/-3, same hunks as `af8e68b`).
  The length wrapper is dropped, because reynir agreed the check "likely belongs to ocaml-ssh-agent" and our 13 Dec
  comment offered exactly that. Commit message now cites `8462c4cb` and says `Refs #19` (the length point of #19 is no
  longer fixed in this repository). Author `faycalbaklouti` noreply, author date kept, unsigned (judge signs).
- Build: the repository has no CI and no tests. Container build with qubes-mirage-firewall's Dockerfile recipe
  (OCaml 5.5.2, opam-repository `29a16ac`, needed for ssh-agent 0.5.0): both master and the rebase build
  (mirage 4.11.2, mirage-qubes 2.1.0, mirage-xen 9.0.1, ssh-agent 0.5.0), no compiler warnings in our files.
  master `2345246b...`, rebase `bf2d7741...`.
- End to end on bare-metal Qubes OS 4.3.2 (qubes-core-qrexec-dom0 4.3.15, KSM off, PVH unikernel 32 MB, Fedora 44
  client with the repo's systemd units):

  | Test | master `2ea4df8` | rebase `0e084a3` |
  |---|---|---|
  | `ssh-add` Ed25519 + RSA from the qube | `communication with agent failed` | both added and listed |
  | sign with key files deleted, verify | `Couldn't find key in agent` | `Good "file" signature` |
  | list via `qubes.SshAgent+foo` | no reply | 2 keys |
  | `ssh-add -d` | fails | removed |
  | old form `qubes.SshAgent dom0` from dom0 | answers | answers |
  | `user:id` from dom0 | `uncaught exception: Invalid_argument` | `Wrong prefix`, rc 0 |

## Decisions and open points for the orchestrator

- Required follow-up (the reply promises it): a PR to reynir/ocaml-ssh-agent that rejects a message length outside
  1..262144 (OpenSSH's `AGENT_MAX_LEN`) in `ssh_agentc_message` (`src/parse.ml:422-426` at `170545b`, v0.5.0) before
  `take32`, with a test in `test/test.ml` (alcotest). Duplicate check done: no issue or PR of ours on
  reynir/ocaml-ssh-agent (search, 14 Dec). Suggested not before 2026-12-15T08:33Z, like the rebase. Push the #20
  rebase only once that is queued or sent; if reynir instead wants the check kept here for now, the old wrapper from
  `af8e68b` ports with a one-line context change (`Flow.write flow resp`).
- reynir asked nothing that a code change would answer; his only question was the documentation reference, which
  the reply answers. Nothing to ask him.
- Not tested: Qubes 4.1 and 4.2 (the format there follows from the qrexec code), Qubes 4.0 (EOL).
- Prose: drafted in this lane on Opus 5.5 (no subagents in lanes); the judge does the independent clarity review.
- Duplicate check: our only items on this repo are #19 and #20; the 13 Dec revision (`MV2-mirage-ssh-agent-20`) is in
  `done/`; nothing of ours was posted after reynir's comments; no other lane works on this.

## Hosts and cleanup

- perf2bm (boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`): qubes `e2e-r19-ssh` and `e2e-r19-sshcli`, policy
  `29-e2e-r19.policy`, kernels and `/root/e2e/R19` removed and checked. No dom0 package swap, no lock needed.
  perf3bm was not used (another lane is swapping `qubes-core-dom0` there).
- aws2: 142 MB scratch under `/srv/lanes/REYNIR-19-REPLY/tmp` (clones, logs, the two images); build trees removed.
  The podman image `localhost/rsa-build` (1.6 GB) is kept for a rebuild if master moves before the push.
