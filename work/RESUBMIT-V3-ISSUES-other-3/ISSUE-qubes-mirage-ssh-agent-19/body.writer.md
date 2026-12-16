# Agent refuses calls from qubes on Qubes OS 4.1+ [bug:mid]

### Description

On Qubes OS 4.1 and later, `ssh-add` in a client qube reports `communication with agent failed`, and the agent console logs `Wrong prefix`. Calls from dom0 without the `+` still work. I found three problems in how the unikernel checks the command and reads frames:

1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls.
2. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations).
3. A qrexec command shorter than the prefix, such as `user:id`, makes `String.sub` raise `Invalid_argument`, which qubes.rexec logs as an uncaught exception.

The check is at https://github.com/reynir/qubes-mirage-ssh-agent/blob/2ea4df8832ca93370d51ca3850411a7ce1d581e3/unikernel.ml#L18-L21 and is unchanged on current master.

### Steps to reproduce

In a client qube whose `ssh-agent.socket` points at the agent:

```
ssh-add -l
```

In dom0, with the agent qube running:

```
qrexec-client -d <agent qube> user:id
```

### Expected

`ssh-add` works through `qubes.SshAgent+`; an oversized message is refused without losing keys; a short command is refused like any other wrong prefix.

### Actual

`ssh-add` fails with `communication with agent failed`; a 40 MiB length header makes the agent run out of memory; `user:id` logs `Invalid_argument("String.sub / Bytes.sub")`.

### Affected versions

Every Qubes release since 4.1, with master up to the current 2ea4df8. There is no workaround in the agent; dom0 calls with the old command form still work.

### Proposed fix

Proposed fix: #20. It replaces the `String.sub` comparison with `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, so both command forms are accepted and a short command cannot raise, and it rejects a message longer than 256 KiB (OpenSSH's `AGENT_MAX_LEN`) as soon as its 4-byte header arrives.

<details><summary><strong>Testing and verification</strong></summary>

I ran master d25eb2a and the #20 branch on bare metal, Qubes OS 4.3.2 with Xen 4.19.6 and qubes-core-qrexec-dom0 4.3.15, as a PVH qube with 32 MB, with a Fedora 44 client using the repository's `ssh-agent.socket` and `ssh-agent@.service`. On master, `ssh-add` of an Ed25519 and an RSA key through `qubes.SshAgent+` failed with `communication with agent failed`; on #20 both keys were added and listed by `ssh-add -l`. On master, the old command form with a 40 MiB length header followed by 25 MiB of data ended in `uncaught exception: Out of memory`, and `user:id` ended in `uncaught exception: Invalid_argument`; on #20 the oversized message is rejected on the header with the keys still loaded, and `user:id` gets `Wrong prefix`. A message of exactly 262,144 bytes is accepted on #20 and one of 262,145 bytes is rejected. AI models found the bugs by code reading, built both unikernels, ran the test and wrote this text; nobody re-ran the test by hand. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

</details>

<details><summary>Decisive lines from the run log</summary>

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

</details>
