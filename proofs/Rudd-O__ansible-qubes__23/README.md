# End-to-End Proof: Rudd-O/ansible-qubes#23

PR head tested: `885091cfa311911c50495996700857290f4f0194` (base: `0134e170a5c7cf14128f9c8c1e4be9c00f7614f1`)

## Environment

- Host: bare-metal Qubes OS 4.3.2 dom0 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`, KSM off in dom0)
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, built `ansible-qubes-0.0.22-1.fc41.noarch.rpm` installed in dom0 and throwaway `fedora-44-xfce` qubes (`qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64`, `Python 3.14.10`)

## Results

| Scenario over live qrexec | Stock RPM (`0134e17`) | PR #23 RPM (`885091c`) |
|---|---|---|
| 50 MiB Bombshell mux frame from target qube | Accepted (`rc=0`, 2.81s) | Rejected (`rc=125`, 0.31s) |
| `stderr_len=2000000000` from target qube | Missed by duplicate `stdout_len` check; read until EOF | Rejected upfront (`AnsibleError: stderr size from remote end is invalid: 2000000000`) |
| `decode_exception` (valid `OSError` / 100 KB field) | Crashed with `UnsupportedOperation('read')` on `stdin` | Decoded `OSError()` cleanly; rejected 100 KB field with `AnsibleError` |
| Regression: `bombshell-client`, `exec_command`, 5 MiB `put_file`+`fetch_file` | Passed (`match=True`) | Passed (`match=True`, SHA-256 verified) |

## Scope Not Covered

Full multi-host `ansible-playbook` orchestration from a dedicated Ansible management VM was exercised at the `Connection` plugin and `bombshell-client` transport layer across dom0 and target qubes; both RPMs and temporary policy files were removed after the run.
