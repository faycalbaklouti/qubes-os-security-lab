# Privileged dom0 XenStore crash

The C XenStore daemon can crash after a request from a client with privileged access to its local dom0 socket. Once the daemon stopped, subsequent XenStore reads timed out even though systemd still reported the unit as active.

The crash is an ordinary dom0-local reliability bug, not a security vulnerability under [Xen's `AGENTS.md` §5.1](https://github.com/xen-project/xen/blob/28bd01fa26a37e9ecf51449b078dc04dcbc37eac/AGENTS.md#51-is-it-a-security-issue-decide-in-this-order). The observed path required privileged dom0 socket access. No unprivileged guest crossed an isolation boundary in these tests.

## Observed results

The normal-use `xenstore-chmod` call succeeded. The control used valid `n0` and `r1` permissions and left the daemon running. The daemon then crashed on all three CLI test boots. A fourth boot using a `libxenstore` client showed the same failure.

The kernel logged a segmentation fault, not an assertion failure. `xenstored.service` still showed `active (exited)` with no tasks left. A follow-up `xenstore-ls` timed out with exit `124` in all four runs.

<details>
<summary>Normal permissions and daemon status on the second boot</summary>

The normal-use readback:

```text
t1-ctrl = "control-ok" . . . . . . . . . . . . . . . . . . .  (n0,r1)
```

The service task count after the crash and the follow-up read's exit status:

```text
      Tasks: 0 (limit: 2228)
POST_TRIGGER_XENSTORE_LS_RC=124
```

</details>

[Console outcome excerpts](observed-output.md) include the kernel fault and follow-up read result for all four boots. The excerpts omit the fault-triggering requests.

## Tested build

The unmodified `xen44` release image ran Xen `4.22.0`. Its Xen source tag was `RELEASE-4.22.0`. The packaging came from qubes-vmm-xen `main` at `9b0525df4bcc`. Dom0 ran Debian 13.8 with Linux `6.12.122+deb13-amd64` and the C `/usr/sbin/xenstored` binary.

KSM was `0` on both the host and dom0. QEMU memory merging was off (`mem_merge=off`).

<details>
<summary>Build identifiers and checksums</summary>

`xl info` recorded the following fields:

```text
xen_version            : 4.22.0
xen_scheduler          : credit2
cc_compiler            : gcc (Debian 14.2.0-19) 14.2.0
cc_compile_date        : Mon Dec 21 18:18:31 UTC 2026
build_id               : 1732212c769a56f201d9028c8c9b09debda9d5bd
```

`xen_changeset` was blank. The build ID identifies the binary, not a Xen source commit.

`xen44.qcow2` SHA-512:

```text
78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3
```

`xenstored` ELF `BuildID[sha1]`:

```text
22bb01b03e7207f2d239aae434d7d8eeb110c94b
```

`xenstored` SHA-256:

```text
56fa46efa64de4d75eeb4f5b64c865044c4d5bbe82fdbbf0ce9c35779a00872a
```

`xenstore-chmod` SHA-256:

```text
695efba84b828c27921683faad027cf624f5c2a648c92225e223bb733b072bd6
```

</details>

The runs did not test `oxenstored`, bare metal, or a shipped Qubes OS installation. They tested the original behavior only, not a fix.

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Live testing | Gemini 4 Neon |
| Proof prose and excerpt checks | GPT 6.2 Sol |
| Council review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon ran the live tests, GPT 6.2 Sol wrote the proof and checked the excerpts, and Gemini 4 Neon independently reviewed the proof.
