Fixes the three protocol bounds bugs from #22, where the controller trusts length fields sent back by the managed qube:

- `connection_plugins/qubes.py` checked `stdout_len` twice and never checked `stderr_len`.
- `decode_exception` read from the write-only `stdin`, so decoding any remote exception crashed with `UnsupportedOperation`. It now reads `stdout`, with a size cap.
- `bombshell-client` accepted `!I` frames of any size. They are now bounded.

Results over real qrexec (`qubes.AnsibleVM` and Bombshell), with the stock and PR RPMs installed in turn:

| Case | Stock `0134e17` | This PR `885091c` |
|---|---|---|
| 50 MiB Bombshell mux frame | accepted, `rc=0` after 2.81 s | aborted, `rc=125` after 0.31 s |
| 5 MiB confirmation frame | `rc=125` after 2.60 s | `rc=125` after 0.08 s |
| `stderr_len=2000000000` | passes the size check, fails later with `2000000000 != 9` | `AnsibleError: stderr size from remote end is invalid` |
| Valid remote `OSError` | `UnsupportedOperation('read')` | decoded as `OSError` |
| 100000-byte exception field | `UnsupportedOperation('read')` | `AnsibleError` before allocation |

Normal use works the same on both: a `bombshell-client` command, `Connection.exec_command`, and a 5 MiB `put_file`/`fetch_file` round-trip with matching SHA-256.

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.x86_64, qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, KSM off): `ansible-qubes-0.0.22-1.fc41.noarch.rpm` was built from both commits and installed across dom0 and two Fedora 44 qubes. Unit and protocol tests pass (3/3 security tests, 16/16 upstream tests, 10 MiB Bombshell output). Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/67b2aea3048a9330c36831af3845a0a6e0f4bd9e/proofs/Rudd-O__ansible-qubes__23/README.md

Fixes #22

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: stock ansible-qubes 0.0.22-1.fc41 RPM (0134e17) on Qubes OS 4.3.2</summary>

```text
=== Rudd-O/ansible-qubes#23 Live End-to-End Proof ===
Date (UTC): 2026-12-12T09:44:00Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
Stock base SHA: 0134e170a5c7cf14128f9c8c1e4be9c00f7614f1
PR #23 head SHA: 885091cfa311911c50495996700857290f4f0194
Python 3.14.10
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64

============================================================
VARIANT: stock
============================================================
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
ansible-qubes-0.0.22-1.fc41           ########################################
ansible-qubes-0.0.22-1.fc41.noarch
ac61c1c81cf698110da56a5cdd6d5a32ad6b39d70615579fff345a0b5e76cfcc  /usr/bin/bombshell-client
1df233a825fda1e311ec3d1d1ce435192b464afaf2c1e0c66bf4f6b6fa3535a8  /usr/bin/qrun
b07e13a6e6b7c58c4dd86ef9491ae3a7f5f06ca8417e258d231f2154d5a6ea12  /usr/bin/qscp
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
ansible-qubes-0.0.22-1.fc41           ########################################
[stock] 1. Live bombshell-client command -> rc=0 stdout='test-ans-tgt\nBOMBSHELL_OK'
[stock] 2a. Live Connection.exec_command -> rc=0 out=b'ANSIBLE_EXEC_OK\n6.18.64-1.qubes.fc41.x86_64'
[stock] 2b. Live 5 MiB put_file+fetch_file -> match=True sha256=2cf273af1fa6ee2eeba0a37bb4034e2c3edaee6828b6b4755948cd9898e7382f
[stock] 3a. Hostile 50 MiB mux frame over live qrexec -> rc=0 elapsed=2.81s errors=[]
[stock] 3b. Hostile 5 MiB confirmation frame over live qrexec -> rc=125 elapsed=2.60s errors=[]
[stock] 3c. Hostile stderr_len=2000000000 over live qrexec -> AnsibleError: stderr size from remote end does not match actual stderr length: 2000000000 != 9
[stock] 3d-valid. decode_exception over live qrexec -> UnsupportedOperation: UnsupportedOperation('read')
[stock] 3d-oversized. decode_exception over live qrexec -> UnsupportedOperation: UnsupportedOperation('read')
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/67b2aea3048a9330c36831af3845a0a6e0f4bd9e/proofs/Rudd-O__ansible-qubes__23/trace-before-stock.log

</details>

<details><summary>After + regression: PR #23 ansible-qubes 0.0.22-1.fc41 RPM (885091c) on Qubes OS 4.3.2</summary>

```text
=== Rudd-O/ansible-qubes#23 Live End-to-End Proof ===
Date (UTC): 2026-12-12T09:44:00Z
Host: bare-metal Qubes OS 4.3.2 dom0
Kernel: 6.18.64-1.qubes.fc41.x86_64
release                : 6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
Stock base SHA: 0134e170a5c7cf14128f9c8c1e4be9c00f7614f1
PR #23 head SHA: 885091cfa311911c50495996700857290f4f0194
Python 3.14.10
qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64
qubes-core-agent-4.3.48-1.fc44.x86_64

============================================================
VARIANT: pr23
============================================================
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
ansible-qubes-0.0.22-1.fc41           ########################################
Cleaning up / removing...
ansible-qubes-0.0.22-1.fc41           ########################################
ansible-qubes-0.0.22-1.fc41.noarch
24cc6dd90bf009966be3e0613450b30b8f8a00952ecfc65b4ada02cc6b168dbd  /usr/bin/bombshell-client
1df233a825fda1e311ec3d1d1ce435192b464afaf2c1e0c66bf4f6b6fa3535a8  /usr/bin/qrun
b07e13a6e6b7c58c4dd86ef9491ae3a7f5f06ca8417e258d231f2154d5a6ea12  /usr/bin/qscp
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
ansible-qubes-0.0.22-1.fc41           ########################################
Cleaning up / removing...
ansible-qubes-0.0.22-1.fc41           ########################################
[pr23] 1. Live bombshell-client command -> rc=0 stdout='test-ans-tgt\nBOMBSHELL_OK'
[pr23] 2a. Live Connection.exec_command -> rc=0 out=b'ANSIBLE_EXEC_OK\n6.18.64-1.qubes.fc41.x86_64'
[pr23] 2b. Live 5 MiB put_file+fetch_file -> match=True sha256=151cf654b1eb4f2b3158788cd4879d24f1bbaf831ca351d197c73f8f6fa21582
[pr23] 3a. Hostile 50 MiB mux frame over live qrexec -> rc=125 elapsed=0.31s errors=[]
[pr23] 3b. Hostile 5 MiB confirmation frame over live qrexec -> rc=125 elapsed=0.08s errors=[]
[pr23] 3c. Hostile stderr_len=2000000000 over live qrexec -> AnsibleError: stderr size from remote end is invalid: 2000000000
[pr23] 3d-valid. decode_exception over live qrexec -> OSError: OSError()
[pr23] 3d-oversized. decode_exception over live qrexec -> AnsibleError: AnsibleError('exception field size from remote end is invalid: 100000')
=== ALL ANSIBLE-QUBES LIVE TESTS COMPLETE ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/67b2aea3048a9330c36831af3845a0a6e0f4bd9e/proofs/Rudd-O__ansible-qubes__23/trace-after-pr23.log

</details>

Written with AI assistance.
