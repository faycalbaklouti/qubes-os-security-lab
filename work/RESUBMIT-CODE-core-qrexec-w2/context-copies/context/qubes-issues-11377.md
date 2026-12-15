# qubes-issues#11377: qrexec-daemon and qrexec-agent fail on control-vchan payloads over 4 KiB [bug:low]
author faycalbaklouti, state OPEN, labels ['C: core', 'P: minor', 'needs diagnosis', 'pr submitted', 'affects-4.3']

### Qubes OS release

Qubes OS 4.3 (`qubes-core-qrexec` `main` `af105736`)

### Brief summary

`qrexec-daemon` and `qrexec-agent` send and receive control-vchan messages in a single `libvchan_send()`/`libvchan_recv()` call. Because the Xen control vchan ring is 4096 bytes, a control payload above 4 KiB fails instead of being chunked.

### Steps to reproduce

1. Send a qrexec control message whose payload exceeds the 4096-byte Xen control vchan ring (e.g., long service command line).
2. Observe `qrexec-daemon` / `qrexec-agent` control-vchan I/O.

### Expected behavior

Control-vchan sends and receives loop across the ring in chunks up to the protocol maximum.

### Actual behavior

The single-shot `libvchan_send()` / `libvchan_recv()` call fails when the payload exceeds 4096 bytes.

### Additional information

Verified on Fedora 41 and Fedora 44 containers with ASan/UBSan (`406/406` `./run-tests` and 3x100k fuzz runs). Not a Qubes OS run.

PR: https://github.com/QubesOS/qubes-core-qrexec/pull/261

ASan/UBSan harness with a 4096-byte ring (Fedora 41):

```text
ASAN PRE-FIX: trigger_ok=False exec_ok=False cli_vm=-1 cli_dom0=125 daemon_rc=1
ASAN POST-FIX: trigger_ok=True exec_ok=True cli_vm=126 cli_dom0=0 daemon_rc=None
```

The new in-repo socket tests time out on `main` (`PRE_SOCK_AGENT_RC=124 PRE_SOCK_DAEMON_RC=124`) and pass in the full run with the fix:

```text
qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_max_size_exec_cmdline PASSED [ 60%]
qrexec/tests/socket/daemon.py::TestDaemon::test_large_ctrl_vchan_messages PASSED [ 71%]
================== 406 passed, 4 warnings in 76.23s (0:01:16) ==================
```

Full log (build, harness, socket tests, `./run-tests`, fuzzers; 2,500 lines, mostly compiler output): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/QubesOS__qubes-issues__11377-11378/01-02-qrexec-fc41.log

Written with AI assistance.


## Comments
