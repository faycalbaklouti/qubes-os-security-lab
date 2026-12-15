I made this smaller. The prefix check is now a single `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, which also removes the short-command crash without code of its own. The 40-line header re-parser is replaced by a 4-line wrapper that rejects a message longer than 256 KiB (OpenSSH's limit) when its length header arrives. The unrelated change of the "wrong prefix" exit code from 0 to 1 is reverted.

Retested on bare-metal Qubes OS 4.3.2: `ssh-add`, signing and `ssh-add -d` work through `qubes.SshAgent+`, a 262,144-byte message is accepted and a 262,145-byte one is rejected, and a 40 MiB header no longer runs the agent out of memory. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/README.md

Would you rather have the length check in ocaml-ssh-agent's parser (`ssh_agentc_message`, where the length is read)? That would cover every user of the library, and I can send it there instead.

Written with AI assistance.
