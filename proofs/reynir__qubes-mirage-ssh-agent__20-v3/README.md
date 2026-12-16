# reynir/qubes-mirage-ssh-agent#20: end-to-end test on bare-metal Qubes OS 4.3.2 [bug:mid]

On master the agent refuses every call from a qube on Qubes OS 4.1 and later, because qrexec sends
`QUBESRPC qubes.SshAgent+ <source>` and the handler only accepts `QUBESRPC qubes.SshAgent ` (with a space). The
branch accepts the service name followed by `+` or by a space. With it, `ssh-add`, signing and key removal work from
a qube. The old form from dom0 still works, and the agent still refuses another service name that shares the
prefix. A command shorter than the prefix no longer raises `Invalid_argument`.

## Code

| | Commit | `dist/qubes-ssh-agent.xen` sha256 |
|---|---|---|
| `master` (after #18) | `2ea4df8832ca93370d51ca3850411a7ce1d581e3` | `2345246b5997666be71b6a985782ccd4e1cc6854c406c3c0fac4ff2a8114a481` |
| earlier tree of this rebase, for comparison: any name starting with `qubes.SshAgent` (tree `fb398ded`) | `0e084a3629319d7466fcd5038436c24de9be83cd` | `bf2d7741342134e86184d73a311f2bbd2f5c079d53b7be6cfcd1d19bd3b9595e` |
| this branch: `+` or space after the name (tree `5233894b14f67deb97d2e4b0ff5db4b7f1c8f630`, unsigned commit) | `66ea7d8c6ddd30fec37e544b422e78d556a312cf` | `79db869e33a54a56ce5da85c8a6880ba05b808a149fff81b6dd8786700acaad7` |

The diff against master changes three lines (`raw/branch.diff`):

```diff
-let prefix = "QUBESRPC qubes.SshAgent "
+let prefix = "QUBESRPC qubes.SshAgent"
...
-  let prefix' = String.sub command 0 (String.length prefix) in
-  if prefix <> prefix'
+  if not (String.starts_with ~prefix:(prefix ^ "+") command
+          || String.starts_with ~prefix:(prefix ^ " ") command)
```

## Build

The repository has no CI and no tests, so the build is the compile check. I built all three images in podman with
the recipe of the qubes-mirage-firewall Dockerfile (Debian trixie snapshot, opam 2.6.1, OCaml 5.5.2). Only the
opam-repository commit differs, `29a16ac60d78831fc8b39f533aaf4d180babc44a`, because master needs ssh-agent 0.5.0.
The commands are `mirage configure -t xen`, `make depend` and `make build` (`raw/build/Containerfile`). The lockfile is the same
for all three (`raw/build/qubes-ssh-agent-xen.opam.locked`): mirage 4.11.2, mirage-qubes 2.1.0, mirage-xen 9.0.1,
ssh-agent 0.5.0, solo5 0.12.1. No compiler warnings for `unikernel.ml` or `agent.ml`. Logs: `raw/build/`.

## Environment

Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.64-1, run on 2026-12-16. The dom0 packages are
`qubes-core-dom0-4.3.53-1` and `qubes-core-qrexec-dom0-4.3.15-1` (`raw/out/versions.txt`).

The agent qube runs the unikernel as a PVH StandaloneVM with 32 MB and no network. The client qube is a Fedora 44 AppVM
with OpenSSH 10.2p1 (`raw/out/versions.txt`). It uses the repository's socket and service units, with only the
target qube name changed. Policy: `qubes.SshAgent * <client> <agent> allow`. The agent
qube boots each image in turn. Driver: `raw/run_v3r20.sh`, client checks: `raw/sshagent_probe.py`. Full output:
`raw/run-all.log`, per image `raw/out/{base,prev,new}/run.txt` and the unikernel console. The qubes, the policy and
the kernels were removed afterwards and the removal checked (`leftover_e2e_v3r20_qubes: 0` at the end of
`raw/run-all.log`).

## Results

| Test (section in `run.txt`) | `master` | earlier tree | this branch |
|---|---|---|---|
| A: `ssh-add` Ed25519 + RSA-2048 from the client qube | `communication with agent failed` | both added | both added |
| A: `ssh-keygen -Y sign -U` with the key files deleted, then `-Y verify` | `Couldn't find key in agent` | `Good "file" signature` | `Good "file" signature` |
| A: list identities through `qubes.SshAgent+foo` (explicit argument) | no reply | `IDENTITIES_ANSWER keys=2` | `IDENTITIES_ANSWER keys=2` |
| A: `ssh-add -d` (RSA key) | fails | `Identity removed` | `Identity removed` |
| B: old form `user:QUBESRPC qubes.SshAgent dom0` from dom0, list identities | answer, 0 keys (none could be added) | answer, 1 key | answer, 1 key |
| E: `user:id` from dom0 (shorter than the prefix) | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, rc 255 | `Wrong prefix`, rc 0 | `Wrong prefix`, rc 0 |
| H: `user:QUBESRPC qubes.SshAgentOther+ dom0` (another name sharing the prefix) | `Wrong prefix`, no reply | answered, 1 key | `Wrong prefix`, no reply |
| F: keys still loaded after E and H | (none loaded) | 1 key | 1 key |

In H the probe prints a `BrokenPipeError` when the agent closes the connection without reading the request. That is
the expected result of a refused call.

Decisive lines, master (`raw/out/base/run.txt`):

```
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpymqva984/id_ed25519": communication with agent failed'
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [WARNING] [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
```

Decisive lines, this branch (`raw/out/new/run.txt`):

```
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmpbmiw5lip/id_ed25519 (e2e-ed25519)'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:hYOULtt5+NbrpcgV1O4Llrw3fOxq+cr0vxCdJFPKKCk'
7_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmpbmiw5lip/id_rsa.pub RSA (e2e-rsa)'
--- H. Other service sharing the prefix (qrexec-client 'user:QUBESRPC qubes.SshAgentOther+ dom0'): list identities
replies: none
```

## Not covered

- I didn't run Qubes 4.1 or 4.2. The `+` there follows from the qrexec code (QubesOS/qubes-core-qrexec@8462c4cb,
  first in R4.1.0).
- The message length limit discussed on #19 is not in this branch. A large length header still makes the agent
  buffer it, as on master.

Written with AI assistance: an AI model wrote the patch and this page and ran the builds and tests, and every result above was checked against the raw logs.

<!-- models: reynir/qubes-mirage-ssh-agent#20 -->
## Models used for each step of reynir/qubes-mirage-ssh-agent#20

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: found in the 9-12 Dec expansion passes, no record ties it to a session) |
| verification | Claude Opus 5.5 (earlier runs: L6-e2e-mirage, MV2, REYNIR-19-REPLY; this tree: lane RESUBMIT-V3-reynir-qubes-mirage-ssh-agent, build and bare-metal Qubes OS 4.3.2 run) |
| code | Claude Opus 5.5 (prefix hunks first by lane MV2; rebase by lane REYNIR-19-REPLY, transcript /srv/lanes/REYNIR-19-REPLY/out.jsonl, 195 of 195 assistant messages claude-opus-5-5; delimiter check by this lane) |
| review | Claude Opus 5.5 (earlier: JQ-MV2 judge, MV review lane), GPT 6.3 Astra (this council: plan round 1, shape round 2, shape round 3 ship on tree 5233894b), GPT 6.3 Astra (body prose round 1: cut and reader on body.md); Gemini 4 Neon via ai-gateway (body prose round 1: cut and reader on title.txt, no cuts) |
| text | Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5; disclosure sentence and lead-sentence reorder by this lane on Claude Opus 5.5); cuts by GPT 6.3 Astra in the body prose round, taken unchanged |
| kind judgement | unknown ([bug:mid] carried from issue #19 and the open PR; not re-judged in this lane, no security claim) |
<!-- /models: reynir/qubes-mirage-ssh-agent#20 -->
