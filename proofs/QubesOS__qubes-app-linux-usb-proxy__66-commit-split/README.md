# qubes-app-linux-usb-proxy#66: per-commit unit runs and the other packages in the patched run

Each commit of the PR passes the unit tests on its own, and the other two rebuilt packages in the patched bare-metal
run don't touch USB code. This page shows both, as an addition to the
[bare-metal test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md)
of QubesOS/qubes-app-linux-usb-proxy#66, where the fix and its test are now separate commits.

## Unit tests per commit

The code didn't change: the final tree is `8de59312baa00ec552cee5e1c11feaf36f6b8895`, the same as the PR's earlier
single commit. The tests ran with Python 3.12.3 on a Linux host, with checkouts of current qubes-core-admin and
qubes-core-qrexec on `PYTHONPATH`. Their commits were `fb2b66d` and `af10573`:

```
PYTHONPATH=src/qubes-core-admin:src/qubes-core-qrexec:. python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3
```

| Tree | Result | Log |
|---|---|---|
| `main` at `4591e95` (base) | 15 tests, OK | [unit/unit-base.log](unit/unit-base.log) |
| fix commit | 15 tests, OK | [unit/unit-fix.log](unit/unit-fix.log) |
| fix and test commits | 16 tests, OK | [unit/unit-fixtest.log](unit/unit-fixtest.log) |
| test commit with the fix reverted | `test_090_invalid_interfaces` fails: `ProtocolError` for `:zz0101:`, and `:E00101:`, `:03010100:` and `:0301:` are not unknown | [unit/unit-reverted.log](unit/unit-reverted.log) |
| both commits on current `main` `9d4e53d` | 16 tests, OK | [unit/unit-onmain-9d4e53d.log](unit/unit-onmain-9d4e53d.log) |

The CI lint command, `mypy --install-types --non-interactive --ignore-missing-imports qubesusbproxy`, reports
"Success: no issues found in 4 source files" on the base and on the branch.

## Other packages in the patched bare-metal run

The patched run installed four rebuilt packages together. Only `qubes-usb-proxy-dom0` carries this change. The other
two source changes fix unrelated bugs and don't touch USB code:

| Package | Built from | Change | Diff |
|---|---|---|---|
| `qubes-usb-proxy-dom0-4.3.6-1.u2vusb` | tag `v4.3.6` | this PR's 12 code lines | [other-packages/qubes-usb-proxy-dom0-u2vusb.diff](other-packages/qubes-usb-proxy-dom0-u2vusb.diff) |
| `qubes-core-dom0-4.3.53-1.u2vcore` | tag `v4.3.53` | block devices: `qubes/ext/block.py`, `templates/libvirt/devices/block.xml` | [other-packages/qubes-core-dom0-u2vcore.diff](other-packages/qubes-core-dom0-u2vcore.diff) |
| `python3-qubesadmin` and `qubes-core-admin-client-4.3.36-1.u2vcli` | tag `v4.3.36` | one line in `qubesadmin/storage.py` | [other-packages/qubes-core-admin-client-u2vcli.diff](other-packages/qubes-core-admin-client-u2vcli.diff) |

The unit runs above use unpatched upstream qubes-core-admin and show the same result as the bare-metal run: the
`qubes-usb-proxy` change alone turns the `ProtocolError` into an unknown interface.

Written with AI assistance: AI models split the commit, ran these unit tests and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-app-linux-usb-proxy#66 -->
## Models used for each step of QubesOS/qubes-app-linux-usb-proxy#66

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | reported by a person, librootorg (QubesOS/qubes-issues#11339, 4 Dec); reproduced by Gemini 4 Carbon (lane EXP-U2, ses_d953e2431ffez50oHtWRFjtI8C, RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Fable 5.2 (EXP-U2-ver, ses_d951eab18ffe5pUmWhSeZmWWoD: bare-metal stock/patched runs and unit tests, 12 Dec); per-commit unit re-runs, reverted arm and mypy by Claude Opus 5.5 (this lane, 16 Dec) |
| code | Claude Fable 5.2 (EXP-U2-ver, ses_d951eab18ffe5pUmWhSeZmWWoD; DEEP-ATTRIB transcript evidence, OpenCode store on the workstation); commit made in EXP-U2-sub (Claude Opus 5.5); commit split and the test commit's message by Claude Opus 5.5 (this lane), no code line changed |
| review | unknown for the original submission (attribution.json: no pre-posting review recorded), GPT 6.3 Astra: plan round 1 (4 blocking points, all answered), shape round 2 (VERDICT ship, tree 8de59312), 16 Dec, GPT 6.3 Astra: prose rounds 1-3 on the body (cuts and reader; all clean), 16 Dec |
| text | Claude Opus 5.5 (prose_writer.py, clean context); cut-only edits by GPT 6.3 Astra (rounds 1-3); one removed history sentence, three WARN rewordings before round 1, the disclosure sentence and the PROOF_URL placeholder by Claude Opus 5.5 (this lane); addendum proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (attribution.json has no kind step); bug:mid re-checked by Claude Opus 5.5 (this lane) and by GPT 6.3 Astra in plan round 1 (kept: denial of service by the USB qube only) |
<!-- /models: QubesOS/qubes-app-linux-usb-proxy#66 -->
