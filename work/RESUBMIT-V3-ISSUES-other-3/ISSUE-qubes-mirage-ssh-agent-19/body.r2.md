On Qubes OS 4.1 and later, `ssh-add` in a client qube reports `communication with agent failed`, and the agent console logs `Wrong prefix`. Calls from dom0 without the `+` still work. There are three problems in how the unikernel checks the command and reads messages:

1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls.
2. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations).
3. A short qrexec command such as `user:id` makes `String.sub` raise `Invalid_argument`.

The check is at [unikernel.ml#L18-L21](https://github.com/reynir/qubes-mirage-ssh-agent/blob/2ea4df8832ca93370d51ca3850411a7ce1d581e3/unikernel.ml#L18-L21), unchanged on current master. I ran master `d25eb2a` on bare-metal Qubes OS 4.3.2. There `ssh-add` failed as above, and `user:id` raised `Invalid_argument`. A message whose header announced 40 MiB, sent with the old command form and followed by 25 MiB of data, ran the agent out of memory.

Proposed fix: #20. With it, an Ed25519 and an RSA key were added, the oversized message was rejected on its header, and `user:id` got `Wrong prefix`. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

<details><summary>Client and agent console, master and #20</summary>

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

Written with AI assistance: AI models found the bugs by code reading, built both unikernels, ran the bare-metal test and wrote this text, and nobody re-ran the test by hand.
