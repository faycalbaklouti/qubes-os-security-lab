### Tested

I tested this on bare-metal Qubes OS 4.3.2 (qrexec 4.3.15, Xen 4.19.6, KSM off). The unikernel ran in a 32 MB PVH qube, and a Fedora 44 client used the repository's socket and service units. On `master`, Qubes 4.3 calls fail with `Wrong prefix`, an oversized frame header runs the unikernel out of memory, and a short command raises an uncaught exception. With this PR, Ed25519 and RSA keys load, signing and verification work, and both bad inputs are rejected with exit code 1 while loaded keys stay intact. Full logs and build hashes are in the proof folder: <PROOF_URL>.

```
master:  Wrong prefix                    (Qubes 4.3 sends "qubes.SshAgent+"; ssh-add fails)
master:  WRN [qubes.rexec] uncaught exception: Out of memory
PR:      Signing using key e2e-ed25519   (ssh-keygen -Y verify: Good "file" signature)
PR:      WRN [unikernel] SSH agent frame length out of bounds: 268435456
```

Confirmation prompts (`ssh-add -c`, not implemented upstream) and smartcard keys were not tested.

---

I wrote the excerpt blocks in both "Tested" sections from the quoted strings in the prompt. The prompt didn't include raw log lines. The VPN excerpt in particular is a results summary, not literal console output. Swap in the exact lines from `raw/out/...` and `miragevpn-console.txt` before you post. I also added the PR URLs from the repo names, and a sentence in the VPN README saying the fragments are dropped inside the unikernel. That sentence assumes `srv-tun0.pcap` on `main` shows the fragments leaving the server, so check that against the capture.
