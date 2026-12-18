# reynir/qubes-mirage-ssh-agent#20, first head `8fda120b`: end-to-end proof

On Qubes 4.3, `master` can't be used at all. qrexec sends the service name as `qubes.SshAgent+`, the unikernel rejects it with `Wrong prefix`, and `ssh-add` fails. With this head, keys load and signing works. This head also fixed two crashes: an oversized frame length makes `master` run out of memory, and a command shorter than 24 bytes raises an uncaught exception.

This head is no longer the PR. On 13 December 2026 it was replaced by a simpler version ([record](../reynir__qubes-mirage-ssh-agent__20-mv2/README.md)). On 16 December 2026 the PR was rebased onto `master` after #18 and reduced to the prefix check alone. The [record of that revision](../reynir__qubes-mirage-ssh-agent__20-v3/README.md) is the one the PR description links. [reynir/qubes-mirage-ssh-agent#20](https://github.com/reynir/qubes-mirage-ssh-agent/pull/20) is open on 18 December 2026.

## Results

| Test | `master` | this head |
|---|---|---|
| `ssh-add` Ed25519 + RSA-2048 over Qubes 4.3 qrexec | `Wrong prefix`, then `ssh-add` fails | both keys load, `ssh-add -l` lists both |
| signing with the private keys deleted from the client | fails | signs, and the signature verifies |
| `ssh-add -d` (RSA key) | not reachable | removes the key cleanly |
| Oversized frame length header | after 25 MiB streamed: `uncaught exception: Out of memory` | rejected on the 4-byte header, exit code 1, loaded keys intact |
| Command shorter than 24 bytes | uncaught exception, `rc=255` | `Wrong prefix`, `rc=1` |

On `master`, `ssh-add` fails with `communication with agent failed`, and `ssh-keygen -Y sign -U` with `Couldn't find key in agent`. On this head, the signing line is `Signing using key e2e-ed25519`, and `ssh-keygen -Y verify` gives `Good "file" signature`. The exception in the last row is `Invalid_argument`; the full log line is [below](#short-command).

### Qubes 4.3 service name

Qubes 4.3 sends `"QUBESRPC qubes.SshAgent+ <client qube>"`. `master` only accepts the old form with a space, so it logs `Wrong prefix` and closes the connection. The private key files were deleted from the client after `ssh-add`, so every signature on this head was made inside the unikernel.

### Oversized frame

`master` never accepts the Qubes 4.3 prefix, so this test used the legacy prefix `"QUBESRPC qubes.SshAgent dom0"` to get `master` into the parser. The request sent a 40 MiB or 256 MiB big-endian length header and then streamed data. On `master`, after 25 MiB the unikernel logged:

```text
WRN [qubes.rexec] uncaught exception: Out of memory
```

On this head, both prefixes are rejected as soon as the header arrives:

```text
WRN [unikernel] SSH agent frame length out of bounds: 268435456   (qubes.SshAgent+, 256 MiB)
WRN [unikernel] SSH agent frame length out of bounds: 41943040    (qubes.SshAgent , 40 MiB)
```

The keys loaded earlier were still listed afterwards.

### Short command

`qrexec-client -d <agent qube> "user:id"`:

- `master` logs `WRN [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, exit code 255.
- This head logs `Wrong prefix`, exit code 1.

## Builds

Both were built with OCaml 4.14.1, Mirage 4.4 and `ocaml-solo5` 0.7.5 using `make tar`. Commit, then the sha256 of `qubes-ssh-agent.xen`:

- Base (`master`): `d25eb2a709c2f07b19a43077f5610502f784e0a0`, `55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097`.
- PR head: `8fda120b1868131168acc32e71bce70971f9dd11`, `8f50c6c183c1ec9501d1802f1a744e21478e4566f8d5c0a1b7cb4a804f9aaa3b`.

## Environment

Bare-metal Qubes OS 4.3.2 with `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `xen-hypervisor-4.19.6-7.fc41` and dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM (Linux memory page merging) was off (`ksm/run=0`).

The agent qube runs the unikernel as a PVH StandaloneVM with 32 MB RAM and no network (`netvm=""`). The client qube is a Fedora 44 AppVM with `openssh-clients-10.2p1-16.fc44` and `qubes-core-qrexec-4.3.15-1.fc44`. It runs the repository's `ssh-agent.socket` and `ssh-agent@.service`, listening on `/var/run/mirage-ssh-agent/qrexec.sock`. In the logs the names of the agent and the client qube end in `-ssh` and `-sshcli`.

A temporary dom0 policy allowed the calls: `qubes.SshAgent * <client> <agent> allow`.

## Not covered

- Confirmation prompts (`ssh-add -c`), which upstream doesn't implement.
- Smartcard keys.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
