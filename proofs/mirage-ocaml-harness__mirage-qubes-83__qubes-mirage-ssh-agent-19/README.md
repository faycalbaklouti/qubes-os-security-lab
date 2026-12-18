# OCaml shim-harness runs behind mirage/mirage-qubes#83 and reynir/qubes-mirage-ssh-agent#19

An OCaml 4.14 shim harness ran the real mirage-qubes and qubes-mirage-ssh-agent modules against crafted peer messages. Nothing was built with the Mirage toolchain or booted. In the unpatched code (`pre`), all 7 parsing tests of `mirage-qubes` and all 4 tests of the SSH agent failed. The `v2` fixes passed all but one clipboard check.

Live tests of the current PRs on bare-metal Qubes OS: [mirage__mirage-qubes__84-rework](../mirage__mirage-qubes__84-rework/README.md) and [reynir__qubes-mirage-ssh-agent__20-v3](../reynir__qubes-mirage-ssh-agent__20-v3/README.md).

## Result

From [`v8-test-output.txt`](v8-test-output.txt) (3026 bytes). Each code version ran two `mirage-qubes` test sets, `sub-a4` (T1 to T7) and `v8` (T8 to T11), and the SSH agent tests S1 to S4.

| Code | T1-T7 | T8-T11 | S1-S4 |
|---|---|---|---|
| `pre` | 7 of 7 fail | 2 fail (T8, T11) | 4 fail |
| `v1` | all pass | 3 fail (T8, T9, T10) | 3 fail (S3 passes) |
| `v2` | 1 fails (T7) | all pass | all pass |

The test names in the file say what each one checks, for example `T1_negative_qrexec_len`, `T5_flow_read_line_advances_newline`, `T8_real_dom0_clipboard_wire_format` and `S1_sign_request_via_qubes43_cmdline_served`.

The file is copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced. Paths under `/srv/` in it are the lab's scratch directories.

Models used: test runs by a model that no record names, publication of the log by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
