# Thread https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 as read on 2026-12-14T15:51Z (GitHub API)

Issue "Hardcoded "qubes.SshAgent " match rejects Qubes 4.1+ calls, plus unbounded frame length and short-command crash [bug:mid]" by faycalbaklouti, open, created 2026-12-11T20:33:11Z, last update 2026-12-14T10:44:08Z. Labels: none.

## Opening text by faycalbaklouti

Three functional/robustness bugs in `qubes-mirage-ssh-agent` (`d25eb2a7`):

1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls.
2. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations).
3. Commands shorter than 24 bytes crash the connection handler.

Tested patch (accepts both Qubes 4.0 and 4.1+ service formats, preserves `ssh-add` key loading, adds a 256 KiB frame cap and short-command bounds check; verified in OCaml 4.14 shim harness):
- [49-qubes-mirage-ssh-agent-functional-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f3f90a5/patches/verified/ecosystem-xenstored-20261211/49-qubes-mirage-ssh-agent-functional-v2.diff)

Full output of the tests mentioned above (verbatim; only lab host names removed):

<details><summary>OCaml shim harness: main, v1 and v2</summary>

OCaml 4.14 shim harness around the real modules; not built with the Mirage toolchain or booted.

```text
### ssh-agent sa_pre: v8 tests
[FAIL] S1_sign_request_via_qubes43_cmdline_served: tx=[]
[FAIL] S2_ssh_add_via_qubes_SshAgent_still_works: identities=0 tx=[]
[FAIL] S3_short_cmd_no_exception: Invalid_argument("String.sub / Bytes.sub")
[FAIL] S4_oversized_frame_rejected: reads=0

RESULT: 4 failed
### ssh-agent sa_v1: v8 tests
[FAIL] S1_sign_request_via_qubes43_cmdline_served: tx=[]
[FAIL] S2_ssh_add_via_qubes_SshAgent_still_works: identities=0 tx=[]
[PASS] S3_short_cmd_no_exception
[FAIL] S4_oversized_frame_rejected: reads=0

RESULT: 3 failed
### ssh-agent sa_v2: v8 tests
[PASS] S1_sign_request_via_qubes43_cmdline_served
[PASS] S2_ssh_add_via_qubes_SshAgent_still_works
[PASS] S3_short_cmd_no_exception
[PASS] S4_oversized_frame_rejected

RESULT: 0 failed
```

(Excerpt: lines before `### ssh-agent sa_pre` are omitted here; they are in the full file.)

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/mirage-ocaml-harness__mirage-qubes-83__qubes-mirage-ssh-agent-19/v8-test-output.txt

</details>

Written with AI assistance.


## comment 7692157126 by reynir, 2026-12-14T08:20:46Z

> 1. Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the hardcoded `"qubes.SshAgent "` prefix check and rejects all calls.

Could you provide a reference to documentation for this?

## comment 7692450422 by reynir, 2026-12-14T08:33:33Z

> 2\. Incoming SSH-agent frame lengths are not bounded (allowing up to 2 GiB allocations).

This makes sense to do. There's no limit in the specification (finally published as RFC 9987!), but it seems that number has been in the openssh code for quite a few years. As you mention in the PR that likely belongs to ocaml-ssh-agent.

## comment 7695928876 by faycalbaklouti (ours), 2026-12-14T10:44:08Z

There's no doc page that spells it out, so the reference is the qrexec code. Since Qubes 4.1, a call without an argument is handled as a call with an empty one. qrexec appends `+` to the service name, so the target gets `user:QUBESRPC qubes.SshAgent+ <source>`. Today that's in [qrexec-daemon.c](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1266), and it came in for 4.1 with [QubesOS/qubes-core-qrexec@8462c4c](https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7). mirage-qubes hands the `QUBESRPC ...` part to the handler unchanged.

One correction to the issue: the check rejects every call from a qube, not every call. A raw `qrexec-client` call from dom0 can still use the old form, which is why the PR accepts both.

Should I move the length check into ocaml-ssh-agent's `ssh_agentc_message` and drop it from #20, or keep it in #20?

Written with AI assistance.
