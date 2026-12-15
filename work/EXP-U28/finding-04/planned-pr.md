TITLE: rpc-policy: show the example in the R4.1+ policy format, for qubes.Filecopy [<kind>:<priority> set by the priority judge]

The example on this page is shown as `/etc/qubes-rpc/policy/qubes.FileCopy` in the R4.0 format. The service `qvm-copy` and `qvm-move` call is `qubes.Filecopy` (lower-case "c"), and service names are case-sensitive. So a file made from this example applies to no request: its allow and deny rules never take effect, and every copy still gets the default prompt.

This shows the same rules in the R4.1+ format that the rest of the documentation uses, with the right service name, and updates the column numbers in the explanation.

Checked with the qrexec policy engine on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0` 4.3.15), with two qubes tagged `work` and one untagged:

| `qubes.Filecopy` request | page as written | this change |
|---|---|---|
| work -> work | ask | allow |
| work -> other | ask | deny |
| other -> work | ask | deny |
| work -> `@default` (`qvm-copy`) | ask, every qube offered | ask, only work qubes offered |

<details><summary>Engine output (page as written, this change, page restored)</summary>

PROOF_TRACE_PLACEHOLDER: finding-04/poc/pol-2.txt

</details>

Proof and raw logs: PROOF_URL_PLACEHOLDER

Written with AI assistance.
