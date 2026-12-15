Title: [low priority] split-ssh: a client qube can remove or lock the keys of a shared agent

### Qubes OS release

Qubes OS 4.3 (qubes-app-linux-split-ssh 1.1.0, main b7082e9)

### Brief summary

`qubes.SshAgent` connects the client qube straight to the vault's `ssh-agent` socket with `socat`, so a client can send any agent request, not only "list keys" and "sign". When several client qubes use the same agent, one compromised client can remove all keys (`ssh-add -D`) or lock the agent with a password of its choice (`ssh-add -x`). The other clients then can't use SSH until the agent is restarted in the vault. It can also add its own keys to the shared agent.

split-gpg2 only forwards an allow-listed set of commands to the agent. Is the same wanted for split-ssh, or is "one agent per client" the intended setup?

### Steps to reproduce

1. Set up split-ssh with one agent `work` used by two client qubes, A and B.
2. In A: `ssh-add -l` shows the vault key. Run `ssh-add -D`, or `ssh-add -x` and enter any password.
3. In B: `ssh-add -l`.

### Expected behavior

Client qubes can only list keys and sign. The request from A is refused and B still sees the key.

### Actual behavior

A gets `All identities removed.` / `Agent locked.` and B gets `The agent has no identities.` B can't sign with the vault key until `ssh-agent` is restarted in the vault.

### Additional information

Reproduced in a Fedora 44 container (OpenSSH 10.2p1, socat 1.8.1.3) with the unmodified `qubes.SshAgent` script, run per connection the way qrexec runs it. Not tested on a live Qubes system. Users can avoid it today by giving each client qube (or each trust level) its own agent name in the policy.

A possible fix is a small filter in place of `socat` that forwards only `SSH2_AGENTC_REQUEST_IDENTITIES`, `SSH2_AGENTC_SIGN_REQUEST` and the `session-bind@openssh.com` extension. A tested patch is ready if you want it.

Written with AI assistance.
