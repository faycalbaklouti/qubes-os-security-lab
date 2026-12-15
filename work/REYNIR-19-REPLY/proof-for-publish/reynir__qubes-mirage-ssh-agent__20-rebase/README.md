# reynir/qubes-mirage-ssh-agent#20 rebased on master after #18: end-to-end test (bare metal)

#20 rebased on master `2ea4df8` (after #18, "update to newer mirage"), keeping only the prefix fix. The message
length limit that was also in #20 moves to ocaml-ssh-agent, as discussed on #19.

On master the agent refuses every call from a qube on Qubes OS 4.3.2 (`Wrong prefix`). With this branch `ssh-add`,
signing and key removal work from a qube, the old command form sent by a raw `qrexec-client` call from dom0 still
works, and a command shorter than the prefix no longer raises `Invalid_argument`.

## Code

| | Commit | `dist/qubes-ssh-agent.xen` sha256 |
|---|---|---|
| `master` (after #18) | `2ea4df8832ca93370d51ca3850411a7ce1d581e3` | `2345246b5997666be71b6a985782ccd4e1cc6854c406c3c0fac4ff2a8114a481` |
| this branch (unsigned commit, tree `fb398deda93b213804c1836f8f7da4e79dec1400`) | `0e084a3629319d7466fcd5038436c24de9be83cd` | `bf2d7741342134e86184d73a311f2bbd2f5c079d53b7be6cfcd1d19bd3b9595e` |

Diff against `master`: `unikernel.ml` +2/-3 (`let prefix = "QUBESRPC qubes.SshAgent"` and
`if not (String.starts_with ~prefix command)` instead of `String.sub` and `<>`).

## Build

The repository has no CI and no tests, so the check is the build itself. Both images were built with the recipe of
mirage/qubes-mirage-firewall's `Dockerfile` (commit `80bdb884`: Debian trixie snapshot, opam 2.6.1, OCaml 5.5.2),
changing only the opam-repository commit to `29a16ac60d78831fc8b39f533aaf4d180babc44a` because master needs
ssh-agent >= 0.5.0: `mirage configure -t xen`, `make depend`, `make build` (podman 4.9.3, `raw/build/Containerfile`).
Both builds locked the same packages (`raw/build/qubes-ssh-agent-xen.opam.locked`): mirage 4.11.2, mirage-qubes 2.1.0,
mirage-xen 9.0.1, ssh-agent 0.5.0, solo5 0.12.1, ocaml-solo5 1.3.5. No compiler warnings for `unikernel.ml` or
`agent.ml`. Logs: `raw/build/`.

## Environment

Bare-metal Qubes OS 4.3.2 (boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`), Xen 4.19.6 (`xen-hypervisor-4.19.6-7`),
dom0 kernel 6.18.64-1, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`. KSM off in dom0.

`e2e-r19-ssh`: the unikernel as a PVH StandaloneVM, 32 MB, no network (qrexec protocol version 4 with dom0).
`e2e-r19-sshcli`: Fedora 44 AppVM (`openssh-clients-10.2p1-16.fc44`, `qubes-core-qrexec-4.3.15-1.fc44`) running the
repository's `ssh-agent.socket` and `ssh-agent@.service` (target qube renamed). Policy
`qubes.SshAgent * e2e-r19-sshcli e2e-r19-ssh allow`. Qubes, policy and kernels were removed afterwards and the removal
checked. Driver: `raw/run_r19.sh`, client checks: `raw/sshagent_probe.py`. Full output: `raw/run-all.log`.

## Results

| Test (section in `run.txt`) | `master` | this branch |
|---|---|---|
| A: `ssh-add` Ed25519 + RSA-2048 from the client qube | `communication with agent failed` | both added, listed by `ssh-add -l` |
| A: `ssh-keygen -Y sign -U` with the key files deleted, then `-Y verify` | `Couldn't find key in agent` | `Good "file" signature` |
| A: list identities through `qubes.SshAgent+foo` (explicit argument) | no reply | `IDENTITIES_ANSWER keys=2` |
| A: `ssh-add -d` (RSA key) | fails | `Identity removed` |
| B: old form `user:QUBESRPC qubes.SshAgent dom0` (raw `qrexec-client` from dom0), list identities | answer, 0 keys (none could be added) | answer, 1 key |
| E: `user:id` (command shorter than the prefix) | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, `rc=255` | `Wrong prefix`, `rc=0`, keys still loaded |

What the unikernel receives, from its console (`raw/out/*/ssh-unikernel-console.txt`), the same in both runs:
`Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"` for calls from the client qube,
`Connection "user":"QUBESRPC qubes.SshAgent+foo e2e-r19-sshcli"` with an explicit argument,
`Connection "user":"QUBESRPC qubes.SshAgent dom0"` for the raw dom0 call, and
`Connection "user":"QUBESRPC qubes.SetMonitorLayout+ dom0"` from dom0 at start. On master every `+` call is followed
by `Wrong prefix`.

## Not covered

- The message length limit is no longer in this branch; a large length header still makes the agent buffer it, as on
  master. The check moves to ocaml-ssh-agent's `ssh_agentc_message`.
- Qubes 4.1 and 4.2 were not run; the format there follows from the qrexec code (`+` added since R4.1.0, commit
  QubesOS/qubes-core-qrexec@8462c4cb).
- Confirmation prompts (`ssh-add -c`) are not implemented upstream.
