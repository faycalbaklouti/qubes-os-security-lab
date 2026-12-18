# reynir/qubes-mirage-ssh-agent#20, simplified revision of 12 Dec: end-to-end test (bare metal)

On `master` the agent refuses every request on Qubes 4.3 (`Wrong prefix`). With this branch, `ssh-add`, signing and key removal work. The agent accepts 256 KiB, rejects one byte more and no longer runs out of memory on a 40 MiB length header.

This is the simplified version of #20 prepared on 12 Dec 2026. The prefix check becomes `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`. A 4-line parser wrapper replaces the 40-line header re-parser and rejects messages longer than 256 KiB (OpenSSH's `AGENT_MAX_LEN`). The exit code for a wrong prefix stays 0 as on `master`.

This branch was pushed to the PR on 13 December 2026 with the same tree. On 16 December 2026 the PR was rebased onto `master` after #18 and reduced to the prefix check alone: the service name followed by `+` or a space. The PR dropped the tested length limit. The [record of that revision](../reynir__qubes-mirage-ssh-agent__20-v3/README.md), which the PR description links, tests the current head. [reynir/qubes-mirage-ssh-agent#20](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20) is open on 18 December 2026.

## Results

Each test names its section in `run.txt`.

| Test | `master` | this branch |
|---|---|---|
| A: `ssh-add` Ed25519 + RSA-2048 | fails | both added, listed by `ssh-add -l` |
| A: sign with the key files deleted, then verify | fails | `Good "file" signature` |
| A: `ssh-add -d` (RSA key) | fails | `Identity removed` |
| B: old command form, list identities | answer, 0 keys | answer, 1 key |
| C: old form, 40 MiB length header then 25 MiB of data | out of memory | rejected on the header (`rc=1`), keys still loaded (F) |
| E: `user:id` | uncaught exception, `rc=255` | `Wrong prefix`, `rc=0` |
| D: add a key whose message is exactly 262,144 bytes | `SUCCESS`, listed | `SUCCESS`, listed |
| D: same with 262,145 bytes | `SUCCESS`, listed | no reply, connection closed, `rc=1` |

Section A calls the agent through `qubes.SshAgent+`, the service name Qubes 4.3 sends. On `master`, `ssh-add` fails there with `communication with agent failed`, and `ssh-keygen -Y sign -U` (then `-Y verify`) with `Couldn't find key in agent`. Section B uses the old command form, `QUBESRPC qubes.SshAgent dom0`. In section C, `master` logs `uncaught exception: Out of memory`. The exact `master` output for E is `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`.

In `run.txt` section D runs after F (the order in the script), so the large-comment keys don't flood the `ssh-add -l` output. The 256 MiB header sent by the client probe (A, step 6) gives `rc=1` on this branch. On `master` it never reaches the parser (wrong prefix).

## Code

- `master`: `d25eb2a709c2f07b19a43077f5610502f784e0a0`, `qubes-ssh-agent.xen` sha256 `55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097` (same as the earlier #20 record).
- This branch (`mv2/service-name-and-length`): `4ca0c4de343da74e865c78f409bc25c54e42430e`, `qubes-ssh-agent.xen` sha256 `93d37a92efb9360da6f59f80fb85908a5461b5c642a81862e36b4a74ba2c7005`.

Diff against `master`: `unikernel.ml` +12/-5. The PR head at the time, `8fda120b`, was +42/-10. The repository has no Dockerfile, so both builds used `build/Dockerfile.sshagent` (Debian bookworm snapshot 20250103, opam 2.3.0, opam-repository `e3ee7cd0`, OCaml 4.14.1, `mirage configure -t xen` + `make depend` + `make tar`), the same steps as the earlier #20 record.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`. KSM (Linux memory page merging) was off in dom0.

- The agent qube (name in the logs ends in `-ssh`): the unikernel as a PVH StandaloneVM, 32 MB, no network.
- The client qube (`-sshcli`): Fedora 44 AppVM (`openssh-clients-10.2p1-16.fc44`, `qubes-core-qrexec-4.3.15-1.fc44`) running the repository's `ssh-agent.socket` and `ssh-agent@.service` (target qube renamed).
- Policy file `/etc/qubes/policy.d/29-e2e-mv2.policy`: `qubes.SshAgent * <client> <agent> allow`.

All were removed afterwards. Driver: `raw/run_ssh.sh`.

## Not covered

Confirmation prompts (`ssh-add -c`) are not implemented upstream. Debug logging was not enabled, so the parser's error text for rejected messages is not in the console. The exit code and the missing reply show the rejection.

<!-- models: reynir/qubes-mirage-ssh-agent#19 -->
## Models used for each step of reynir/qubes-mirage-ssh-agent#19

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (bare-metal run in the proof) |
| review | earlier: Claude Opus 5.5; council (this lane): plan, cut and reader critiques by GPT 6.3 Astra (openai/gpt-6.3-astra), rounds recorded in council_record |
| text | Claude Fable 5.1 (prose_writer.py, clean context, writer gate: Fable 5.2 constrained) wrote the draft; Claude Opus 5.5 (this lane) wrote the fact sheet and made the edits after the writer and after the cut, recorded in RESPONSES.md |
| kind judgement | [bug:mid] kept from the original filing (judge unknown); confirmed as a functional bug by the round-1 critic GPT 6.3 Astra |
<!-- /models: reynir/qubes-mirage-ssh-agent#19 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
