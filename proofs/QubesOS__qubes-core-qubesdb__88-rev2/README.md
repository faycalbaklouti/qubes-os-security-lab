# QubesOS/qubes-core-qubesdb#88: limit how much a qube can store in dom0

Root in a qube can make dom0 keep everything the qube writes to its QubesDB. With
this change, dom0's copy stops at 16 MiB of entries and values. Further writes from the qube get
an error reply. Writes from dom0 are not limited.

The tested branch has tree `f8f46463` (commit `ecd32b7a`). The RPMs were built from `c2578e46`,
which has the same tree and an older commit message. The stock build is the PR's base, `main` at
`ec6e8299`. The branch is one commit on `main`, so reverting it gives the stock build.

The run used bare-metal Qubes OS 4.3.2 with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and
Fedora 44 qubes, on 16 Dec 2026. KSM was off (`/sys/kernel/mm/ksm/run` = 0). This matters
because the result is a dom0 RSS figure.

## Result

| | Stock (`main` ec6e8299) | This PR |
|---|---|---|
| dom0 `qubesdb-daemon` RSS for the qube, before -> after the flood | 2,196 -> 124,072 KiB | 2,208 -> 18,716 KiB |
| entries under `/l3/` in dom0's copy | 40,000 | 5,418 |
| dom0 daemon log | nothing | 34,582 x `database size limit reached, refusing write from VM` |

In the flood, root in the qube runs `qubesdb-write` for 40,000 entries of 3,000 bytes, about
117 MiB (`scripts/flood.sh`). In both qubes `qubesdb-write` reports success. The qube's own copy
keeps all 40,000 entries. Only dom0's copy is limited.

After the flood, both builds behave the same in normal use. A dom0 write reaches the qube.
`qubesdb-rm /l3/` in the qube empties both copies. A new write from the qube then reaches dom0. A
watch fires in the qube. `systemctl restart qubes-db` in the qube reconnects and keeps the values.
The qube shuts down normally. The 9-byte write made just before the removal still fit under the
limit, so it shows no refusal. The handler check below covers refusals at the boundary.

## Normal database sizes

`scripts/dbsize.py` read the databases of all running qubes on three dom0s, counting 96 bytes per
entry plus the value bytes, as the PR does. The largest was sys-firewall with 11,238 bytes. Then
came sys-net with 3,781 and a Windows qube with 3,435. Other qubes used about 1,700 bytes
(`traces/03-normal-database-sizes.txt`). The limit is over 1,000 times the largest.

## Handler check

The repository has no unit-test target, so this check is not part of the PR.
`scratch/admit_check.c` feeds write messages to `handle_vchan_data()` of a dom0-side daemon. It
uses the vchan stubs of `fuzz/db-daemon_fuzzer.c` and runs with ASan and UBSan. These cases pass
on the final tree:

- fill to refusal, with a `QDB_RESP_ERROR` reply and the refused payload consumed
- exact fit to 16,777,216 bytes, and one entry over refused
- equal-size and shrinking replacement at the limit accepted
- growth past the limit refused, with the old value kept
- reuse of the room freed by a removal

An earlier draft, `b98912f1`, did not credit a replaced value. It fails the equal-size
replacements (`traces/04-handler-boundary-check.txt`). `scratch/size_check.c` checks the counter
itself. gcc and clang build the daemon cleanly with its `-Wall -Werror`. The `-Wall -Wextra`
warning count is 37 before and after. Windows was not built here. Upstream CI builds it.

## Setup

- `build/` holds the container build. Fedora 41 builds the dom0 packages and Fedora 44 the qube
  packages, with qubes-builderv2's `generate-spec` and `rpmbuild`. The hashes are in
  `build/rpms.sha256`.
- `scripts/setup.sh` makes two template clones, one with the stock and one with the PR packages.
  While each qube started, the script held the host lock and installed the matching dom0 package
  for a few seconds (`scripts/swap-start.sh`). It then put the stock 4.3.3 RPMs back, and `rpm -V`
  was clean. The hash of each qube's dom0 daemon matches the binary in its RPM
  (`traces/01-setup-and-dom0-package-swaps.txt`). dom0's own qubesdb service kept running.
- `scripts/tqdb2.sh` is the run. Its raw output is `traces/02-flood-stock-vs-revision.txt`.
- The lane removed all throwaway qubes afterwards.

The model for each step is listed in [MODELS.md](MODELS.md).

Written with AI assistance: the code, tests, runs and this page were produced by AI, and the results above are copied verbatim from the run logs.

<!-- models: QubesOS/qubes-core-qubesdb#88 -->
## Models used for each step of QubesOS/qubes-core-qubesdb#88

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| code | anthropic/claude-opus-5-5 (lane RESUBMIT-V3-core-qubesdb; transcript /srv/lanes/RESUBMIT-V3-core-qubesdb/out.jsonl, 278 of 278 assistant messages claude-opus-5-5; no code reused from the old head or other lanes) |
| text | anthropic/claude-opus-5-5 (prose_writer.py, reported model=claude-opus-5-5), cut by openai/gpt-6.3-astra (prose round); disclosure line added by the lane |
| review | openai/gpt-6.3-astra: plan round 1 (blocking, answered), openai/gpt-6.3-astra: patch round 2 (blocking, fixed), openai/gpt-6.3-astra: shape round 3 on tree f8f46463, ship, openai/gpt-6.3-astra: prose round 1, clean |
| finding | original PR lane: model not on record |
<!-- /models: QubesOS/qubes-core-qubesdb#88 -->
