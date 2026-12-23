# Read-only evidence audit

The three reports contain 26 in-scope rows. This audit verifies the ordinary correctness claims in two Batch 10 rows and leaves 24 rows without a verdict. It does not validate security vulnerability reproductions or their release reachability. A blank verdict in `VERDICTS.tsv` means not reviewed, not refuted.

I checked the saved logs and relevant portions of the fixtures against the local source snapshots. No harness or live Qubes test was run. Release columns describe the pinned source only, not the state of installed packages. The batch directories and source trees were not changed.

## Batch 10, lead 7: USB device identity round trip

`Q44-G-0094-03`: `duplicate` at the decoder-defect level (`[bug:low]`). This fixture shows a listing-path symptom of the defect previously recorded as USB-1. It does not repeat the earlier assignment-path test.

- Log: `QUBES-HARNESS-BATCH10/RESULTS.md:116–120` matches `work/h07_q44_g_0094_03_0095_01.log:2–6` and `:14–18`. The two runs report `UnknownDevice` after a literal device ID differs from its decoded header. The wildcard output is separate: `_` is deliberately interpreted as a wildcard. The log does not establish a wildcard-handling defect.
- Source: In r44 `qubes-core-admin/qubes/device_protocol.py:549–558,610–658`, the string parser shares the qrexec device-ID decoder, which substitutes the unknown-interface marker within the ID. `:207–218,1181–1220` compares the parsed header ID with the serialized property and falls back to `UnknownDevice` on mismatch. The relevant functions match in r43, where the deserialize path starts at `:1162`. The USB proxy's `qubesusbproxy/core3ext.py:393–407` (r43) and `:394–408` (r44) builds the ID using the serial.
- Fixture: `work/h07_q44_g_0094_03_0095_01.py:5–29,31–70,93–100` selects each tree and calls the real serializer and parser. It uses fake VM/domain objects and builds the record in memory. It does not exercise the actual USB producer, device enumeration RPC, or `qvm-device usb ls`. The recorded observations support the parser result, not a live listing result.
- Prior coverage: `qubeswave/ref/tracker/verification/verified-patches/expansion/reviews/gemini-4-carbon-v3-unified-and-gw1-review.md:130–135` records the same literal-underscore conversion and identity mismatch as USB-1. `qubeswave/ref/tracker/work/N2-core-fresh/logs/admin_device_matrix.pre.jsonl:3–4` records that mismatch in a separate API path. The targeted `history.tsv` and `DELTA.md` searches did not identify another exact record. This verdict does not review the grouped `Q44-G-0095-01` facet.

## Batch 10, lead 11: Interrupted QubesDB list read

`Q44-G-0053-04`: `confirmed-source` (`[bug:low]`) for the Linux client API error path only. An interrupted read can leave an unfinished list response on a handle that reports it is still connected. Reusing that handle is not equivalent to starting a fresh request.

- Log: `QUBES-HARNESS-BATCH10/RESULTS.md:166–167` matches `work/h11_q44_g_0053_04.log:4–5`. The report's compile line is abbreviated; the log contains the r44 compiler invocation and its exit status separately at `:1–2`. The exit record reports signal 6 in the test child, not in a shipped Qubes service.
- Source: In both trees, `qubes-core-qubesdb/client/qdb-client.c:321–345` returns failure on a negative read without invalidating the Linux handle. `:440–497` frees the partial list without finishing the response or invalidating the handle. `:374–408` expects the next response to match the next command. The implementation file and both referenced headers (`include/qubesdb.h` and `include/qubesdb-client.h`) are byte-identical across the pinned trees. The stored runtime log is r44 only.
- Fixture: `work/h11_q44_g_0053_04.c:26–68,70–115` uses a real Unix socket pair and the real client functions, but substitutes the daemon and initializes a private handle directly instead of calling `qdb_open()`. The signal is injected without `SA_RESTART`, and timing and thread delivery can vary. The stored run supports the client API observation under those conditions. It does not establish normal service signal handling, daemon behavior, or an allocation-failure result.
- Prior coverage: `qubeswave/ref/tracker/audit/phase1/qubesdb.md:112–138` already documents leaving the stream connected after a short header read and discusses interrupted I/O. This is substantial overlap. The checked material did not identify a separate recorded `EINTR`-during-list test with a subsequent read on the same handle. Targeted searches of `history.tsv` and `DELTA.md` did not identify one either.

## Coverage

| Batch | In-scope rows | Rows with a scoped verdict | Without a verdict |
| --- | ---: | ---: | ---: |
| 3 | 8 | 0 | 8 |
| 10 | 10 | 2 | 8 |
| 11 | 8 | 0 | 8 |
| Total | 26 | 2 | 24 |

Grouped IDs follow the original report rows. The notes column identifies which facet a scoped verdict covers.
