I made this smaller: the prefix check is one `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"`, the 40-line header re-parser is a 4-line check that rejects messages over OpenSSH's 256 KiB limit, and the exit-code change is reverted. Retested on bare-metal Qubes OS 4.3.2; results are in the description. Would you rather have the length check in ocaml-ssh-agent's `ssh_agentc_message`, where the length is read?

Written with AI assistance.
