# mirage/mirage-qubes#84: end-to-end test of the revised branch

This page tests four parsing fixes for Mirage unikernels over real Xen vchan on bare-metal Qubes OS 4.3.2. On `main`, `Flow.read_line` returns `""` after the first line, clipboard messages from dom0 are rejected, a QubesDB path that fills the 64-byte field raises `Not_found`, and a negative body length raises `Invalid_argument`. With the branch, all four behave as intended, and `qubes-mirage-firewall` built against it works as a ProxyVM just like the `main` build.

PR: https://github.com/mirage/mirage-qubes/pull/84

## Code

| | Commit | Tree |
|---|---|---|
| `main` | `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` | |
| drop the newline from stdin_buf in Flow.read_line | `43a5fa375c872bff1a29fdd92a38589f3cc439bd` | `6636eb08` |
| decode MSG_CLIPBOARD_DATA as raw bytes | `cb69f19a3896b463af0ffaff3eee20a70d5e8140` | `95ae9fcc` |
| accept a QubesDB path that fills the 64-byte field | `2064e523877910ceddd89850d413c4566238ce22` | `7740cefe` |
| reject a negative body size in Msg_chan.recv | `60a50fece3b333ba7bdae9d23c08b71e2522874d` | `db789b82ed629f4273de3b150ffa4b114cb708ff` |

The commit hashes are those of the unsigned branch. Signing changes the hashes but not the trees, so compare the tree of the pushed head with `db789b82`. The diff against `main` touches 4 files, +11/-22 (`build/final.diff`, `build/commits.txt`).

This revision differs from the branch tested on 12 Dec in one function. `Flow.read_line` now splits its buffer with the module's existing `split` helper instead of its own `String.index`/`String.sub` code. The behaviour is the same, but the source changed, so every run below was repeated on the new tree.

## Builds

Each commit was built with `dune build @install`, and `dune runtest` was run on each, in an opam switch with OCaml 5.5.2 (`build/percommit.sh`, `build/percommit-build.log`). All exit 0. The repository has no test suite, so `dune runtest` runs nothing.

Two unikernels were built against `main` and against the branch, with `mirage-qubes` and `mirage-qubes-ipv4` pinned to the commit under test (`build/uk.sh`, lock files in `build/`):

| Unikernel | `main` sha256 | branch sha256 |
|---|---|---|
| test peer unikernel (`raw/mq84-peer-unikernel.ml`, 48 MB) | `379bc19e320df4c51d672684414e83fc8dd6ab834e3a759ea24856f65ccf258f` | `48431cc79cb40c913336c8525fb373569a0d9cd5b73d7beb4c1e0ec0fd63d72f` |
| `qubes-mirage-firewall` 1c582c8 (64 MB) | `4c3e49ece3e085c8c91dd1eec0a0dd25538b091e230b2d63af3e125c6d9a0280` | `5a8866bcf1da4447a80c9a3cb197c5965130726b1c3b039fb7b8649aaaaa098f` |

The firewall's `main` build has the same hash as the `main` build in the 12 Dec record. The test peer's `main` hash differs from that record because it was built with a different builder image. The `main` build also serves as the reverted arm: reverting the four commits gives exactly the tree of `main`.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1, `qubes-core-dom0-4.3.53-1`, `qubes-core-qrexec-dom0-4.3.15-1`, `qubes-db-dom0-4.3.3-1`. KSM was off in dom0 (`raw/out/versions.txt`). This record doesn't depend on timing or memory accounting.

The test peer unikernel connects `Qubes.DB`, `Qubes.GUI` or `Qubes.RExec` over Xen vchan to a throwaway Fedora 44 qube with `qubes-libvchan-xen-4.2.8`. That qube plays dom0's side with `libvchan` from Python (`raw/mq84_peer.py` for DB and GUI, `raw/mq84_rexec_peer.py` for qrexec). The drivers are `raw/run_mq84.sh` (DB, GUI and the firewall regression) and `raw/run_rexec.sh` (qrexec cases), started by `raw/wrap.sh`. The `rexec_*` logs come from `run_rexec.sh`, which uses the qrexec peer. All throwaway qubes and kernel directories were removed afterwards.

## Results

| Test (log in `raw/out/{base,new}/`) | `main` | branch |
|---|---|---|
| `Flow.read_line` on `alpha\nbeta\n` plus a 60,000-byte line split across chunks (`rexec_readlines.txt`) | `alpha`, then `""` five times until the test stops (`STUCK_CAP_6`) | `alpha`, `beta`, the 60,000-byte line, `EOF` |
| `MSG_CLIPBOARD_DATA` in gui-daemon's format (`gui_clipboard.txt`) | `Got invalid CLIPBOARD_DATA msg from dom0` | `debug_window [0]: Clipboard_data: "hello-qubes-clipboard"` |
| QubesDB entry with a 64-byte path, no NUL (`db_nonul64.txt`) | `[MQ84-DB] failed: Not_found` | key synced, later write `/live/after64` ACKed (`ty=7`) |
| QubesDB length -1 (`db_neg.txt`) | `Fatal error: exception Invalid_argument("String.sub / Bytes.sub")` | `Fatal error: exception Failure("Msg_chan: invalid body size -1")` |
| GUI length -5 (`gui_neg.txt`) | `failed: Invalid_argument("String.sub / Bytes.sub")` | `failed: Failure("Msg_chan: invalid body size -5")` |
| qrexec length -1 (`rexec_negframe.txt`) | `read_line exn: Invalid_argument("String.sub / Bytes.sub")` | `read_line exn: Failure("Msg_chan: invalid body size -1")` |
| QubesDB 100,000-byte, GUI 20 MiB and qrexec 100,000-byte lengths (`*_oversize.txt`, `rexec_hugeframe.txt`) | same on both | same on both (the branch adds no upper bound) |

With a negative QubesDB length the test unikernel still stops, because its QubesDB connection fails. Only the error changes: a clear `Failure` from the length check instead of an `Invalid_argument` from `String.sub`.

After the negative and the 100,000-byte qrexec frames, the test peer's follow-up ping on a new data vchan fails with `libvchan_write returned -1`. It fails on both builds (`rexec_negframe.txt`, `rexec_hugeframe.txt`), so this comes from the test peer, not from the branch. The 12 Dec record saw the same thing.

## Regression check: `qubes-mirage-firewall` as a ProxyVM

Logs: `raw/out/fw-regression-{base,new}/run.txt` and `fw-console.txt`.

Both builds behave the same. QubesDB firewall rules sync (`New firewall rules for 10.137.0.24`). dom0's `qubes.SetDateTime` call reaches the handler, which reads its input with `Flow.read_line` (`TODO: set time to "2026-12-12 10:45:00"`). The client qube behind the firewall passes ping, DNS, UDP echo and HTTP.

## Not covered

The clipboard case was sent by the test peer in gui-daemon's wire format, not by a real gui-daemon. The format comes from `gui-daemon/xside.c` in QubesOS/qubes-gui-daemon (`MSG_CLIPBOARD_DATA`: header with `untrusted_len` set to the data length, then the raw bytes). The branch adds no limit on the length of a line without a newline. The `rexec_longline.txt` case sends one and then ends the stream, and both builds return `EOF`. Limits are a question in mirage/mirage-qubes#85.

Earlier records of the same tests: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

Written with AI assistance: AI models wrote the patch, built it and ran these tests on bare-metal Qubes OS 4.3.2, and wrote this page, with no step done by hand.

<!-- models: mirage/mirage-qubes#84 -->
## Models used for each step of mirage/mirage-qubes#84

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json after DEEP-ATTRIB: found in the 9-12 Dec expansion passes, no record ties the item to the session that found it) |
| verification | Claude Opus 5.5: earlier bare-metal runs by lanes L6-e2e-mirage and MV2 (attribution.json); the new bare-metal run on the final tree, the per-commit builds and the unikernel builds by Claude Opus 5.5 (this lane, all 508 assistant messages claude-opus-5-5, no refusal fallback) |
| code | Claude Opus 5.5 (this lane, every changed line written in this session; replaces the MV2 commits, also Claude Opus 5.5 per attribution.json but with no transcript on aws2). read_line now uses the existing split helper after shape round 2 |
| review | earlier: Claude Opus 5.5 (review lane MV and judge JQ-MV2, per attribution.json), council (this lane): plan round 1, shape rounds 2 and 3, and the cut-only prose round with reader test, all by GPT 6.3 Astra (openai/gpt-6.3-astra) |
| text | body drafted by Claude Opus 5.5 through prose_writer.py (clean context, WRITER-OUT model=claude-opus-5-5), cut by GPT 6.3 Astra in the prose round; FACTS.md, commit messages, the fold lines from the new run, the disclosure sentence and the proof README by Claude Opus 5.5 (this lane). The original 11 Dec body was by Gemini 4 Neon (attribution.json) and is fully replaced |
| kind judgement | [bug:low] kept: judge JQ-MV2 (Claude Opus 5.5) found no security impact (DB and GUI peers are dom0; for qrexec the change only swaps the exception); the round-1 critic GPT 6.3 Astra agreed |
<!-- /models: mirage/mirage-qubes#84 -->
