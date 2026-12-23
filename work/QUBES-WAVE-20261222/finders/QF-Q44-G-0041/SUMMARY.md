# Audit Summary: Q44-G-0041

- Chunk: `Q44-G-0041` (`r44`, class `G`, 314 lines across 4 files in `qubes-core-qrexec/libqrexec/`: `txrx-vchan.c`, `unix-server.c`, `vchan_timeout.c`, `write-stdin.c`)
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Function Counts

- Total functions: 8
- Clean: 7 (`ppoll_vchan`, `write_vchan_all`, `read_vchan_all`, `get_server_socket`, `do_accept`, `qubes_wait_for_vchan_connection_with_timeout`, `write_stdin`)
- Lead: 1 (`flush_client_data`)
- Unreachable: 0
- Not-built: 0

## Leads by Confidence

### High
- None

### Medium
- None

### Low
- `LEAD Q44-G-0041-01` (`qubes-core-qrexec/libqrexec/write-stdin.c:37`): `flush_client_data()` returns `0` (`WRITE_STDIN_OK`) without calling `buffer_free(buffer)` when `fd == -1`. Combined with `close_stdin()` in `libqrexec/process_io.c` leaving `stdin_buf` non-empty, `qrexec_process_io()` fails its `!buffer_len(stdin_buf)` exit check after peer vchan disconnect without `MSG_DATA_EXIT_CODE`, wedging `qrexec-client` (dom0, until VM shutdown; skipping `-k` kill) or `qrexec-client-vm` (peer qube, indefinitely even after peer VM destruction) in a 10 s `ppoll()` loop. Same code exists in `r43`. Already recorded internally in `ref/tracker/proofs/QubesOS__qubes-core-qrexec__client-hangs-after-peer-dies` as a `bug:low` reliability bug (unfixed upstream in `r43`/`r44`); rated `low` security confidence because a malicious peer can already stall a single call by leaving `data_vchan` open.

## Gate Verification

- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0041 LEDGER.tsv`: `OK Q44-G-0041 rows=8` (exit 0)
