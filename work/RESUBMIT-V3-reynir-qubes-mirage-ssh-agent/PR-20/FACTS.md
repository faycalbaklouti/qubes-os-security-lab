# FACTS: reynir/qubes-mirage-ssh-agent#20 (branch fix/qubes41-service-and-frame-bounds, base master 2ea4df8)

Title: Accept the Qubes 4.1+ service name [bug:mid]
Kind: bug (functional: the agent can't be used from a qube). No security claim.

## Symptom (V)
- `ssh-add` in a qube can't use the agent on Qubes 4.1 and later: it reports `communication with agent failed`, and
  the unikernel logs `Wrong prefix` for every call from a qube.

## Who and when (V)
- Anyone running this unikernel on Qubes 4.1, 4.2 or 4.3 and calling it from a qube through `qubes.SshAgent`, for
  example with the repository's `ssh-agent.socket`. Every call, from the first one.

## Cause (V)
- Since Qubes 4.1, qrexec passes a call without an argument as if it had an empty one, so the command the unikernel
  receives is `QUBESRPC qubes.SshAgent+ <source>` (QubesOS/qubes-core-qrexec@8462c4cb). The handler only accepts
  `QUBESRPC qubes.SshAgent ` (with a space).
- The reference for the format was given on #19:
  https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7695928876

## The change (V)
- The handler accepts the service name followed by `+` (Qubes 4.1+, with or without an argument) or by a space (the
  old form, which a raw `qrexec-client` call from dom0 can still send). Other names that share the prefix, such as
  `qubes.SshAgentOther`, are still refused, as on master.
- It uses `String.starts_with` instead of `String.sub` + `<>`. `String.sub` raised `Invalid_argument` on a command
  shorter than the prefix (for example `user:id` from dom0); now such a command gets `Wrong prefix` like any other.

## Limit that changes the merge decision (V, one sentence)
- The message length check from #19 isn't part of this change, so #19 stays open for that point: use
  `Related to #19`, not `Fixes`. Don't promise another PR.

## Verification (T: three to five plain sentences)
- Built master and this branch with `mirage configure -t xen`, `make depend` and `make build` in a container
  (OCaml 5.5.2, mirage 4.11.2, mirage-qubes 2.1.0, ssh-agent 0.5.0, the same lockfile for both). The repository has
  no tests or CI.
- Ran each image on bare-metal Qubes OS 4.3.2 as the agent qube, used from a Fedora 44 qube through the
  repository's socket and service units.
- master: `ssh-add` fails; `user:id` from dom0 raises `Invalid_argument`.
- this branch: adding Ed25519 and RSA keys, signing with the key files deleted, `ssh-add -d` and a call with an
  explicit argument (`qubes.SshAgent+foo`) work; the old form from dom0 still answers; `qubes.SshAgentOther+` and
  `user:id` get `Wrong prefix`.
- Not run: Qubes 4.1 and 4.2 (the format there follows from the qrexec commit above).
- Proof page with full logs: PROOF_URL

## Decisive lines (F), verbatim: one plain fold per run

master (from raw/out/base/run.txt):
```
2a_ssh_add_ed25519: rc=1 out='Could not add identity "/tmp/tmpymqva984/id_ed25519": communication with agent failed'
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [INFO] [unikernel] Wrong prefix
[2026-12-16 05:40:11] 2026-12-16T05:40:11-00:00: [WARNING] [qubes.rexec] uncaught exception: Invalid_argument("String.sub / Bytes.sub")
```

this branch (from raw/out/new/run.txt):
```
2a_ssh_add_ed25519: rc=0 out='Identity added: /tmp/tmpbmiw5lip/id_ed25519 (e2e-ed25519)'
5_ssh_keygen_verify_sig: rc=0 out='Good "file" signature for tester with ED25519 key SHA256:hYOULtt5+NbrpcgV1O4Llrw3fOxq+cr0vxCdJFPKKCk'
7_ssh_add_d_rsa: rc=0 out='Identity removed: /tmp/tmpbmiw5lip/id_rsa.pub RSA (e2e-rsa)'
--- H. Other service sharing the prefix (qrexec-client 'user:QUBESRPC qubes.SshAgentOther+ dom0'): list identities
replies: none
```

## Layout
- Visible: symptom, cause, change, the limitation sentence. No headings.
- Bold fold `<details><summary><strong>Testing and verification</strong></summary>` with three to five plain
  sentences, ending with the proof link.
- Then two plain folds, one per run (master, this branch), each with only the decisive lines above.
- Last line written by the writer: `Related to #19`. The lane adds the disclosure sentence after it.

## References
- Related to #19.
- QubesOS/qubes-core-qrexec@8462c4cb.

## Not for the text
- PR history (the earlier length wrapper, the rebase after #18): the body describes the branch as it is now.
- Lab host and qube names.
