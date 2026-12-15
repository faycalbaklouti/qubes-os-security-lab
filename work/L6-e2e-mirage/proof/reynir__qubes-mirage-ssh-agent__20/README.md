# qubes-mirage-ssh-agent#20: end-to-end proof

On Qubes 4.3, `master` can't be used at all. qrexec sends the service name as `qubes.SshAgent+`, the unikernel rejects it with `Wrong prefix`, and `ssh-add` fails. With the PR head, keys load and signing works. The PR also fixes two crashes: an oversized frame length makes `master` run out of memory, and a command shorter than 24 bytes raises an uncaught exception.

PR: https://github.com/reynir/qubes-mirage-ssh-agent/pull/20

## Results

| Test | `master` | PR head |
|---|---|---|
| `ssh-add` Ed25519 + RSA-2048 over Qubes 4.3 qrexec | `Wrong prefix`, `communication with agent failed` | both keys load, `ssh-add -l` lists both |
| `ssh-keygen -Y sign -U` with private keys deleted from the client | `Couldn't find key in agent` | `Signing using key e2e-ed25519`, then `ssh-keygen -Y verify` gives `Good "file" signature` |
| `ssh-add -d` (RSA key) | not reachable | removes the key cleanly |
| Oversized frame length header | after 25 MiB streamed: `uncaught exception: Out of memory` | rejected on the 4-byte header, exit code 1, loaded keys intact |
| Command shorter than 24 bytes | `uncaught exception: Invalid_argument("String.sub / Bytes.sub")`, `rc=255` | `Wrong prefix`, `rc=1` |

### Qubes 4.3 service name

Qubes 4.3 sends `"QUBESRPC qubes.SshAgent+ e2e-l6-sshcli"`. `master` only accepts the old form with a space, so it logs `Wrong prefix` and closes the connection. The private key files were deleted from the client after `ssh-add`, so every signature on the PR head was made inside the unikernel.

### Oversized frame

`master` never accepts the Qubes 4.3 prefix, so this test used the legacy prefix `"QUBESRPC qubes.SshAgent dom0"` to get `master` into the parser. The request sent a 40 MiB or 256 MiB big-endian length header and then streamed data. On `master`, after 25 MiB the unikernel logged:

```
WRN [qubes.rexec] uncaught exception: Out of memory
```

On the PR head, both prefixes are rejected as soon as the header arrives:

```
WRN [unikernel] SSH agent frame length out of bounds: 268435456   (qubes.SshAgent+, 256 MiB)
WRN [unikernel] SSH agent frame length out of bounds: 41943040    (qubes.SshAgent , 40 MiB)
```

The keys loaded earlier were still listed afterwards.

### Short command

`qrexec-client -d e2e-l6-ssh "user:id"`:

| | Log | Exit code |
|---|---|---|
| `master` | `WRN [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")` | 255 |
| PR head | `Wrong prefix` | 1 |

## Builds

| | Commit | `qubes-ssh-agent.xen` sha256 |
|---|---|---|
| Base (`master`) | `d25eb2a709c2f07b19a43077f5610502f784e0a0` | `55e9580e31f40cbe0836dcb5bb3dacbe907b43e6f792c463178f7102464a4097` |
| PR head | `8fda120b1868131168acc32e71bce70971f9dd11` | `8f50c6c183c1ec9501d1802f1a744e21478e4566f8d5c0a1b7cb4a804f9aaa3b` |

Both were built with OCaml 4.14.1, Mirage 4.4 and `ocaml-solo5` 0.7.5 using `make tar`.

## Environment

Bare-metal Qubes OS 4.3.2:

- `qubes-core-dom0-4.3.53-1.fc41`
- `qubes-core-qrexec-dom0-4.3.15-1.fc41`
- `xen-hypervisor-4.19.6-7.fc41`
- dom0 kernel `6.18.64-1.qubes.fc41.x86_64`
- KSM off (`ksm/run=0`)

## Topology

`e2e-l6-ssh` runs the unikernel as a PVH StandaloneVM with 32 MB RAM and no network (`netvm=""`).

`e2e-l6-sshcli` is a Fedora 44 AppVM with `openssh-clients-10.2p1-16.fc44` and `qubes-core-qrexec-4.3.15-1.fc44`. It runs the repository's `ssh-agent.socket` and `ssh-agent@.service`, listening on `/var/run/mirage-ssh-agent/qrexec.sock`.

A temporary dom0 policy allowed the calls:

```
qubes.SshAgent * e2e-l6-sshcli e2e-l6-ssh allow
```

## Not covered

- Confirmation prompts (`ssh-add -c`), which upstream doesn't implement.
- Smartcard keys.
