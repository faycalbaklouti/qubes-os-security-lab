Target: comment on https://github.com/QubesOS/qubes-issues/issues/1962 (no new issue, no PR)

---

There's now a tested version of the filtering proxy discussed above: <PROOF_URL> (three small commits on qubes-app-linux-split-ssh main). `qubes.SshAgent` runs a short Python filter instead of `socat`. It forwards only key listing, signing and the `session-bind@openssh.com` extension, and refuses everything else.

I ran it on Qubes OS 4.3.2 with a vault, two client qubes and a real `ssh` login to a third qube. With the current package, client A could remove all keys, lock the agent, add its own key, and make the vault's agent load a PKCS#11 module from the vault's `/usr/lib64`, whose token key then showed up for client B. With the filter all four requests were refused. B still logged in with ed25519, RSA and a destination-constrained key (`ssh-add -h`), and that key was still refused for another host. Twenty simultaneous logins from one client dropped some connections with both versions, a few more with the filter (10-14 of 20, against 13-20). I didn't test Debian or minimal templates.

This is hardening and not urgent. I can open a PR on qubes-app-linux-split-ssh if you want the filter.

Written with AI assistance.
