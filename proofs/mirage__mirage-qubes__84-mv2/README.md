# mirage/mirage-qubes#84, split revision: end-to-end test (bare metal)

The split version of #84 prepared on 12 Dec 2026 (not pushed to the PR at the time of this record): four small
commits on `main` with the three functional fixes from #83 and one negative-size check in `Msg_chan.recv`. The
size caps, `start_connection` handling and dom0-message checks of the earlier PR head are not included.

## Code

| | Commit |
|---|---|
| `main` | `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` |
| this branch (`mv2/small-fixes`) | `a113f5b` read_line, `7c62389` clipboard, `3ebc2b1` DB path, `bd97c030b3cab284654d05dd17b02b586442692c` Msg_chan |

Diff against `main`: 4 files, +8/-14 (the current PR head `96213ff1` is 5 files, +103/-48). Patches:
`build/patches/`.

Two unikernels were built against each side with an image made from `qubes-mirage-firewall`'s `Dockerfile`, with
`mirage-qubes` and `mirage-qubes-ipv4` pinned to the commit under test (`build/build.sh`, `.opam.locked` files in
`build/`):

| Unikernel | `main` sha256 | this branch sha256 |
|---|---|---|
| peer test unikernel (`raw/mq84-peer-unikernel.ml`, 48 MB) | `c4aedfa55745c2b7518dfc786459efd28995b11207f5005c2cd1e21fc93e66d5` | `56e31a9123ba08f48c0915a8ff52c496c2112953edfad5f293b7233e6a0bba30` |
| `qubes-mirage-firewall` 1c582c8 (64 MB) | `4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280` | `fbf2893c3fd6da9fd32d1e668018979355cd7962eb98027be7b61d500e846ed9` |

The `main` builds reproduce the hashes of the earlier #84 record.

## Environment

Bare-metal Qubes OS 4.3.2 (second bare-metal host, boot_id `ef0697c8-6fe4-404b-a5cb-a2e10a927de9`), Xen 4.19.6
(`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1`,
`qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. KSM off in dom0.

The peer test unikernel (`e2e-mv2-mq`) connects `Qubes.DB`, `Qubes.GUI` or `Qubes.RExec` over real Xen vchan to
a throwaway Fedora 44 qube `e2e-mv2-peer`, which plays the other side with `libvchan` from Python
(`raw/mq84_peer.py` for DB and GUI, `raw/mq84_rexec_peer.py` for qrexec). Drivers: `raw/run_mq84.sh` (DB, GUI,
firewall regression) and `raw/run_rexec.sh` (qrexec cases; the first driver's qrexec cases used the wrong peer
script and timed out at the handshake on both builds, so they were re-run with the qrexec peer). Same scripts as
the earlier #84 record, with renamed qubes. All qubes and kernel dirs were removed afterwards.

## Results

| Test (log in `raw/out/{base,new}/`) | `main` | this branch |
|---|---|---|
| `Flow.read_line` on `alpha\nbeta\n` + a 60,000-byte line split across chunks (`rexec_readlines.txt`) | `alpha`, then `""` five times until the test stops (`STUCK_CAP_6`) | `alpha`, `beta`, the 60,000-byte line, `EOF` |
| `MSG_CLIPBOARD_DATA` in gui-daemon's format (`gui_clipboard.txt`) | `Got invalid CLIPBOARD_DATA msg from dom0` | `Clipboard_data: "hello-qubes-clipboard"` |
| QubesDB entry with a 64-byte path, no NUL (`db_nonul64.txt`) | `[MQ84-DB] failed: Not_found`, no ACK for the later write | key synced, later write `/live/after64` ACKed (`ty=7`) |
| QubesDB length -1 (`db_neg.txt`) | `Fatal error: exception Invalid_argument("String.sub / Bytes.sub")` | `Fatal error: exception Failure("Msg_chan: invalid body size -1")` |
| GUI length -5 (`gui_neg.txt`) | `failed: Invalid_argument("String.sub / Bytes.sub")` | `failed: Failure("Msg_chan: invalid body size -5")` |
| qrexec length -1 (`rexec_negframe.txt`) | `read_line exn: Invalid_argument("String.sub / Bytes.sub")` | `read_line exn: Failure("Msg_chan: invalid body size -1")` |
| QubesDB 100,000, GUI 20 MiB, qrexec 100,000 lengths; 80 KB line without newline | same as this branch | waits / buffers as on `main` (no upper bounds in this branch) |

With a negative QubesDB length the test unikernel still stops, because its QubesDB connection fails; the change
is that the error is a clear `Failure` raised at the length check rather than an `Invalid_argument` from
`String.sub`. Whether a bad QubesDB message should end the unikernel is unchanged and out of scope.

`qubes-mirage-firewall` as a ProxyVM (`fw-regression-{base,new}/run.txt`), built against each side: QubesDB rules
sync (`New firewall rules`), dom0's `qubes.SetDateTime` call works (`rc=0`, it reads through `Flow.read_line`),
and the client's ping, DNS, UDP echo and HTTP all work on both.

The qrexec 100,000-byte case also sends a follow-up ping on a new data vchan. That ping answered on `main` in the
first run and failed with `libvchan_write returned -1` on this branch; a second run failed the same way on both
builds (`rexec_hugeframe-run1.txt`, `rexec_hugeframe.txt`), so it is flaky in the test peer and not a difference
between the builds. This branch doesn't touch that path (a positive size passes the new check unchanged).

## Not covered

The `badport` and `exit0` cases of the earlier record test code that is no longer changed here, so they were
not run.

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
