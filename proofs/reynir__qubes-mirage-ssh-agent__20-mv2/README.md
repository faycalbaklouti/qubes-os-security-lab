# reynir/qubes-mirage-ssh-agent#20, simplified revision: end-to-end test (bare metal)

The simplified version of #20 prepared on 12 Dec 2026 (not pushed to the PR at the time of this record): the
prefix check becomes `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, the 40-line header re-parser is
replaced by a 4-line parser wrapper that rejects messages longer than 256 KiB (OpenSSH's `AGENT_MAX_LEN`), and
the exit code for a wrong prefix stays 0 as on `master`.

On `master` the agent refuses every request on Qubes 4.3 (`Wrong prefix`). With this branch `ssh-add`, signing
and key removal work, a message at the 256 KiB limit is accepted, one byte more is rejected, and a 40 MiB length
header no longer runs the agent out of memory.

## Code

| | Commit | `qubes-ssh-agent.xen` sha256 |
|---|---|---|
| `master` | `d25eb2a709c2f07b19a43077f5610502f784e0a0` | `55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097` (same as the earlier #20 record) |
| this branch (`mv2/service-name-and-length`) | `4ca0c4de343da74e865c78f409bc25c54e42430e` | `93d37a92efb9360da6f59f80fb85908a5461b5c642a81862e36b4a74ba2c7005` |

Diff against `master`: `unikernel.ml` +12/-5 (the current PR head `8fda120b` is +42/-10). The repository has
no Dockerfile; both builds used `build/Dockerfile.sshagent` (Debian bookworm snapshot 20250103, opam
2.3.0, opam-repository `e3ee7cd0`, OCaml 4.14.1, `mirage configure -t xen` + `make depend` + `make tar`), the
same steps as the earlier #20 record. The `master` build gives the same hash as that record.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), Xen 4.19.6, dom0 kernel
6.18.66-2, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`. KSM off in dom0.

`e2e-mv2-ssh`: the unikernel as a PVH StandaloneVM, 32 MB, no network. `e2e-mv2-sshcli`: Fedora 44 AppVM
(`openssh-clients-10.2p1-16.fc44`, `qubes-core-qrexec-4.3.15-1.fc44`) running the repository's
`ssh-agent.socket` and `ssh-agent@.service` (target qube renamed). Policy file
`/etc/qubes/policy.d/29-e2e-mv2.policy`: `qubes.SshAgent * e2e-mv2-sshcli e2e-mv2-ssh allow`. All removed
afterwards. Driver: `raw/run_ssh.sh`.

## Results

| Test (section in `run.txt`) | `master` | this branch |
|---|---|---|
| A: `ssh-add` Ed25519 + RSA-2048 through `qubes.SshAgent+` | `communication with agent failed` | both added, listed by `ssh-add -l` |
| A: `ssh-keygen -Y sign -U` with the key files deleted, then `-Y verify` | `Couldn't find key in agent` | `Good "file" signature` |
| A: `ssh-add -d` (RSA key) | fails | `Identity removed` |
| B: old command form `QUBESRPC qubes.SshAgent dom0`, list identities | answer, 0 keys | answer, 1 key |
| C: old form, 40 MiB length header then 25 MiB of data | `uncaught exception: Out of memory` | rejected on the header (`rc=1`), keys still loaded (F) |
| E: `user:id` | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, `rc=255` | `Wrong prefix`, `rc=0` |
| D: add a key whose message is exactly 262,144 bytes | `SUCCESS`, listed | `SUCCESS`, listed |
| D: same with 262,145 bytes | `SUCCESS`, listed | no reply, connection closed, `rc=1` |

In `run.txt` section D runs after F (the order in the script), so the large-comment keys don't flood the
`ssh-add -l` output. The 256 MiB header sent by the client probe (A, step 6) gives `rc=1` on this branch; on
`master` it never reaches the parser (wrong prefix).

## Not covered

Confirmation prompts (`ssh-add -c`) are not implemented upstream. Debug logging was not enabled, so the parser's
error text for rejected messages is not in the console; the exit code and missing reply show the rejection.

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
