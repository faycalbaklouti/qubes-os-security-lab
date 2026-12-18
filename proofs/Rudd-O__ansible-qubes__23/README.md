# ansible-qubes#23: bounded frames and lengths in the qubes connection plugin, live in dom0 (merged)

A managed qube could make the Ansible controller read without a size limit. The connection plugin checks `stdout_len` twice instead of checking `stderr_len`, and `bombshell-client` accepted any frame size. On bare-metal Qubes OS 4.3.2 on 12 December 2026, with the controller in dom0, a target qube sent a 50 MiB frame and a 2,000,000,000-byte `stderr_len`. The stock package accepted the frame and read the stderr data until EOF, and the package with this PR rejected both. Normal transfers worked with both. See [Files](#files) for the live log.

The pull request is [Rudd-O/ansible-qubes#23](https://github.com/Rudd-O/ansible-qubes/pull/23), for [Rudd-O/ansible-qubes#22](https://github.com/Rudd-O/ansible-qubes/issues/22). This record tested its head `885091cfa311911c50495996700857290f4f0194`, on `0134e170a5c7cf14128f9c8c1e4be9c00f7614f1`. Rudd-O merged it on 12 December 2026 at 18:52 UTC, with that head, as `af38a2e`, closed #22 as completed, and tagged 0.0.23 two minutes later.

## Results

Each scenario ran over live qrexec from a target qube to the controller in dom0, once with the stock RPM `0134e17` and once with the PR RPM `885091c`:

- a 50 MiB Bombshell mux frame: stock accepted it (`rc=0`, 2.81s), and the PR rejected it (`rc=125`, 0.31s).
- `stderr_len=2000000000`: stock missed it and read until EOF. The PR rejected it up front with `AnsibleError: stderr size from remote end is invalid: 2000000000`.
- `decode_exception` with a valid `OSError` and with a 100 KB field: stock crashed with `UnsupportedOperation('read')` on `stdin`. The PR decoded `OSError()` cleanly and rejected the 100 KB field with `AnsibleError`.
- normal use, `bombshell-client`, `exec_command`, and a 5 MiB `put_file` and `fetch_file`: passed with both (`match=True`), and the PR run verified the SHA-256.

## Environment

- Host: bare-metal Qubes OS 4.3.2 dom0 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`). KSM was off in dom0, and nothing here depends on timing or memory.
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch` and `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`. The built `ansible-qubes-0.0.22-1.fc41.noarch.rpm` was installed in dom0 and in throwaway `fedora-44-xfce` qubes (`qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64`, `Python 3.14.10`).

## Not covered

A full multi-host `ansible-playbook` run from a dedicated Ansible management qube. The test exercised the `Connection` plugin and the `bombshell-client` transport across dom0 and the target qubes. Both RPMs and the temporary policy files were removed after the run.

## Files

| File | What it holds |
|---|---|
| [e2e-live-dom0.log](e2e-live-dom0.log) | the live run |
| [trace-before-stock.log](trace-before-stock.log), [trace-after-pr23.log](trace-after-pr23.log) | the stock and PR traces |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the traces and the test summary written for the PR description |

The earlier unit tests behind the issue are in [Rudd-O__ansible-qubes__issue-22](../Rudd-O__ansible-qubes__issue-22/README.md).

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
