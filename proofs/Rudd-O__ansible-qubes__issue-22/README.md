# ansible-qubes: the length-bound tests behind Rudd-O/ansible-qubes#22

Unit tests and byte-identical transfer checks covered the Ansible connection plugin for Qubes and its transfer client, with a simulated target and not real qubes. The transfer client is `bombshell-client`. On the unpatched code the three security tests failed. On the patched code they passed, large transfers stayed byte-identical, and the probe suites passed.

[Rudd-O/ansible-qubes#22](https://github.com/Rudd-O/ansible-qubes/issues/22) reported the bugs, and [Rudd-O/ansible-qubes#23](https://github.com/Rudd-O/ansible-qubes/pull/23) fixed them. Rudd-O merged the pull request and closed the issue as completed on 12 December 2026. [The record of #23](../Rudd-O__ansible-qubes__23/README.md) has the live test in dom0.

## What the logs show

| File | What it shows |
|---|---|
| [`ansible-v0-security-pytest.log`](ansible-v0-security-pytest.log) | the unpatched code: `3 failed`. The plugin calls `read(-1)` for `stderr_len` and in `decode_exception`, and `bombshell-client` buffers a 2 GiB frame. |
| [`ansible-v1-security-pytest.log`](ansible-v1-security-pytest.log) | the patched code: `3 passed` |
| [`ansible-v1-large-transfers.log`](ansible-v1-large-transfers.log) | a 5 MiB `put_file` and `fetch_file` payload and a 10 MiB `bombshell` output, both byte-identical |
| [`ansible-v1-probe-final.log`](ansible-v1-probe-final.log) | the local probe suite, `11/11 passed` |
| [`ansible-v1-master-probe-final.log`](ansible-v1-master-probe-final.log) | the master-side local suite, `5/5` |

The large-transfer log starts with a Python `TypeError` traceback before its two PASS lines. The log doesn't show what raised it.

Only lab host names, addresses and instance IDs were changed in the logs. Paths refer to the test machine's scratch directories.

| File | Bytes |
|---|---|
| [`ansible-v0-security-pytest.log`](ansible-v0-security-pytest.log) | 6658 |
| [`ansible-v1-security-pytest.log`](ansible-v1-security-pytest.log) | 557 |
| [`ansible-v1-large-transfers.log`](ansible-v1-large-transfers.log) | 234 |
| [`ansible-v1-probe-final.log`](ansible-v1-probe-final.log) | 656 |
| [`ansible-v1-master-probe-final.log`](ansible-v1-master-probe-final.log) | 293 |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
