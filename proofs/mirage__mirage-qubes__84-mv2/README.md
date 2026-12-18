# mirage/mirage-qubes#84, split revision of 12 Dec: end-to-end test on bare-metal Qubes OS

This is the split version of #84 prepared on 12 Dec 2026: four small commits on `main` with the three functional fixes from #83 and one negative-size check in `Msg_chan.recv`. The size caps, the `start_connection` handling and the dom0-message checks of the earlier PR head are not included. Over real Xen vchan, the branch fixed `Flow.read_line`, clipboard data from dom0 and 64-byte QubesDB paths, and it turned negative lengths into a clear `Failure`. `qubes-mirage-firewall` built against it worked as before.

This branch was pushed to the PR on 13 December 2026 with the same trees. The PR was revised again on 16 December 2026 (head `9675fafc`): `Flow.read_line` now uses the module's existing `split` helper. The [record of that revision](../mirage__mirage-qubes__84-rework/README.md), which the PR description links, repeats every run on the new tree. [mirage/mirage-qubes#84](https://github.com/mirage/mirage-qubes/pull/84) is open on 18 December 2026.

## Results

Logs: `raw/out/{base,new}/`.

| Test | `main` | this branch |
|---|---|---|
| Reading several lines and a 60,000-byte line | stuck after the first line | every line, then `EOF` |
| dom0-format clipboard data | rejected | data delivered |
| QubesDB 64-byte path, no NUL | `Not_found`, later write not ACKed | key synced, later write ACKed |
| QubesDB length -1 | exception | `Failure` at the length check |
| GUI length -5 | exception | `Failure` at the length check |
| qrexec length -1 | exception | `Failure` at the length check |
| Large lengths, 80 KB line without newline | same as this branch | waits or buffers as on `main` |

Test output and logs:

1. `Flow.read_line` on `alpha\nbeta\n` and a 60,000-byte line split across chunks (`rexec_readlines.txt`). `main`: `alpha`, then `""` five times until the test stops (`STUCK_CAP_6`). This branch: `alpha`, `beta`, the 60,000-byte line, `EOF`.
2. `MSG_CLIPBOARD_DATA` in gui-daemon's format (`gui_clipboard.txt`). `main`: `Got invalid CLIPBOARD_DATA msg from dom0`. This branch: `Clipboard_data: "hello-qubes-clipboard"`.
3. QubesDB entry with a 64-byte path and no NUL (`db_nonul64.txt`). `main`: `[MQ84-DB] failed: Not_found`, and no ACK for the later write. This branch: the key is synced, and the later write `/live/after64` is ACKed (`ty=7`).
4. QubesDB length -1 (`db_neg.txt`). `main`: `Fatal error: exception Invalid_argument("String.sub / Bytes.sub")`. This branch: `Fatal error: exception Failure("Msg_chan: invalid body size -1")`.
5. GUI length -5 (`gui_neg.txt`). `main`: `failed: Invalid_argument("String.sub / Bytes.sub")`. This branch: `failed: Failure("Msg_chan: invalid body size -5")`.
6. qrexec length -1 (`rexec_negframe.txt`). `main`: `read_line exn: Invalid_argument("String.sub / Bytes.sub")`. This branch: `read_line exn: Failure("Msg_chan: invalid body size -1")`.
7. QubesDB 100,000, GUI 20 MiB and qrexec 100,000 lengths, and an 80 KB line without a newline: the same on both builds. This branch waits or buffers as `main` does, because it has no upper bounds.

With a negative QubesDB length the test unikernel still stops, because its QubesDB connection fails. The length check now raises `Failure` instead of `Invalid_argument` from `String.sub`.

The qrexec 100,000-byte case also sends a follow-up ping on a new data vchan. That ping answered on `main` in the first run and failed with `libvchan_write returned -1` on this branch. A second run failed the same way on both builds (`rexec_hugeframe-run1.txt`, `rexec_hugeframe.txt`), so it is flaky in the test peer and not a difference between the builds. This branch doesn't touch that path: a positive size passes the new check unchanged.

## Normal use: `qubes-mirage-firewall` as a ProxyVM

Built against each side (`fw-regression-{base,new}/run.txt`): QubesDB rules sync (`New firewall rules`), and the `qubes.SetDateTime` call from dom0 works (`rc=0`). That call reads through `Flow.read_line`. The client's ping, DNS, UDP echo and HTTP all work on both builds.

## Code and builds

- `main`: `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15`.
- This branch (`mv2/small-fixes`): `a113f5b` read_line, `7c62389` clipboard, `3ebc2b1` DB path, `bd97c030b3cab284654d05dd17b02b586442692c` Msg_chan.
- Diff against `main`: 4 files, +8/-14. The PR head at the time, `96213ff1`, was 5 files, +103/-48. Patches: `build/patches/`.

Two unikernels were built against each side with an image made from the `Dockerfile` of `qubes-mirage-firewall`, with `mirage-qubes` and `mirage-qubes-ipv4` pinned to the commit under test (`build/build.sh`, `.opam.locked` files in `build/`). The `main` builds reproduce the hashes of the earlier #84 record.

- Peer test unikernel (`raw/mq84-peer-unikernel.ml`, 48 MB): `main` `c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5`, this branch `56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30`.
- `qubes-mirage-firewall` 1c582c8 (64 MB): `main` `4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280`, this branch `fbf2893c3fd6da9fd32d1e668018979355cd7962eb98027be7b61d500e846ed9`.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. KSM (Linux memory page merging) was off in dom0.

The peer test unikernel connects `Qubes.DB`, `Qubes.GUI` or `Qubes.RExec` over real Xen vchan to a throwaway Fedora 44 qube. In the logs their names end in `-mq` and `-peer`. The Fedora qube plays the other side with `libvchan` from Python (`raw/mq84_peer.py` for DB and GUI, `raw/mq84_rexec_peer.py` for qrexec). Drivers: `raw/run_mq84.sh` (DB, GUI, firewall regression) and `raw/run_rexec.sh` (qrexec cases). The first driver's qrexec cases used the wrong peer script and timed out at the handshake on both builds, so they were re-run with the qrexec peer. The scripts are the same as in the earlier #84 record, with renamed qubes. All qubes and kernel dirs were removed afterwards.

## Not covered

The earlier `badport` and `exit0` tests were omitted because this branch no longer changes that code.

<!-- models: mirage/mirage-qubes#83 -->
## Models used for each step of mirage/mirage-qubes#83

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 |
| review | this rework: plan round 1 by Gemini 4 Neon (GPT 6.3 Astra returned no critique), prose rounds 2 and 3 by GPT 6.3 Astra; pre-judge 16 Dec: Claude Opus 5.5; earlier reviews: unknown (RESUBMIT-ATTRIB: no pre-posting review record) |
| text | this rework: drafted by Claude Fable 5.1 (prose_writer), pre-council fixes and the round-3 lead by Claude Opus 5.5, cuts by GPT 6.3 Astra; earlier versions: Gemini 4 Neon (first body), Claude Opus 5.5 (12 Dec edit) |
| kind judgement | unknown for the original tag; kept bug:low by this lane (Claude Opus 5.5) |
<!-- /models: mirage/mirage-qubes#83 -->

<!-- models: mirage/mirage-qubes#85 -->
## Models used for each step of mirage/mirage-qubes#85

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB) |
| verification | Claude Opus 5.5 |
| review | this rework: plan and prose council by GPT 6.3 Astra; earlier: Claude Opus 5.5 (judge JQ-MV2); pre-judge 16 Dec: Claude Opus 5.5 |
| text | this rework: drafted by Claude Fable 5.1 (prose_writer), pre-council fixes by Claude Opus 5.5, cuts by GPT 6.3 Astra; earlier versions: Claude Opus 5.5 (13 Dec body) |
| kind judgement | unknown for the original tag; kept feat:low by this lane (Claude Opus 5.5) |
<!-- /models: mirage/mirage-qubes#85 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
