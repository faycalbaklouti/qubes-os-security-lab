# FACTS: QubesOS/qubes-core-qubesdb#88 (revision)

Title: `daemon: limit how much a qube can store in dom0 [bug:low]`
Kind: bug, priority low (set by the orchestrator; not a security claim; no service failure shown).

## Symptom

- dom0 runs one `qubesdb-daemon` per qube. That daemon stores every write the qube's own
  qubesdb daemon forwards over the vchan, with no limit on how much it keeps.
- Root in a qube (anything that can write to the qube's local qubesdb socket) can make that dom0
  process use more and more memory by adding new keys.
- Observed: root in a qube wrote 40,000 entries of 3,000 bytes (about 117 MiB) with
  `qubesdb-write`; dom0's daemon for that qube grew from 2,196 KiB to 124,072 KiB RSS and held all
  40,000 entries.

## Cause

- `handle_write()` in `daemon/db-cmds.c` stores any well-formed write from the vchan;
  `struct qubesdb` has no notion of its own size.

## Change (one commit, 3 files, +26)

- `struct qubesdb` gets a `size` counter: bytes of entries (`sizeof(struct qubesdb_entry)`, 96 on
  x86_64) plus their values. `qubesdb_write()` and `qubesdb_remove()` keep it up to date; they are
  the only places that add, replace or free entries.
- `handle_write()` in dom0's daemon (`client == NULL`, `d->remote_name` set) refuses a write from
  the qube that would take `size` past `QDB_VM_MAX_SIZE` (16 MiB). When the cheap check fails, it
  looks up the key so that replacing a value counts the old value as freed.
- A refused write goes through the existing `discard_data_and_send_error()`: the payload is read
  and dropped, dom0's daemon answers `QDB_RESP_ERROR` to the qube's daemon and keeps the connection.
  It logs `database size limit reached, refusing write from VM`.
- Writes from dom0 (local clients of dom0's daemon, for example qubesd) are never refused. dom0's
  own entries do count toward the size.
- Nothing changes in the qube's daemon.

## Why this design

- The store owns its size; the command handler owns the policy of who may grow it. No per-entry
  owner flag, no second counter, no new helper; the refusal reuses the helper the maintainer asked
  for in #72 ("Or, simply use `discard_data_and_send_error` here").
- Counting each entry's struct size bounds empty-value entries with the same limit.
- 16 MiB: measured normal sizes of dom0's copies (counted the same way) are 1.7 to 11 KB
  (sys-firewall 11,238 bytes, sys-net 3,781, a Windows qube 3,435, AppVMs about 1,700), so the
  limit is over 1,000 times what normal qubes use.
- Out of scope, left for other work: blocking vchan I/O (QubesOS/qubes-issues#7269) and the queue
  of replies to a qube that stops reading (open PR #80 by starius). Earlier versions of this PR
  touched both; they were removed. Don't mention earlier versions in the body.

## Verification

- Where: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, Fedora 44
  qubes, KSM off (`/sys/kernel/mm/ksm/run` = 0). 16 Dec 2026.
- Builds: RPMs of `main` `ec6e8299` (stock, the PR's base) and of this branch (tree `f8f46463`),
  fc41 for dom0 and fc44 for the qube, built with qubes-builderv2's `generate-spec` and `rpmbuild`
  in Fedora containers. Each qube ran one build in the qube and as its dom0 `qubesdb-daemon` (the
  `/proc/<pid>/exe` SHA-256 matches the binary in the RPM). dom0's own qubesdb service was not
  touched; the stock packages were reinstalled after each qube start (`rpm -V` clean).
- The reverted state is the stock build: the branch is one commit on `main`, so reverting it gives
  `main`'s tree.
- Decisive lines (from traces/02-flood-stock-vs-revision.txt):

```text
e2e-rv3qdb-q0: dom0 daemon RSS 2196 -> 124072 KiB, entries under /l3/ in dom0's copy: 40000, 168 s
  dom0 daemon log: 0 x ''
e2e-rv3qdb-q88: dom0 daemon RSS 2208 -> 18716 KiB, entries under /l3/ in dom0's copy: 5418, 168 s
  dom0 daemon log: 34582 x 'database size limit reached, refusing write from VM'
```

  (q0 = stock build, q88 = this branch; the flood is `qubesdb-write` run as root in the qube.)
- Normal use, same result on both builds, before and after the flood: the qube starts and reads
  `/name`; a dom0 write reaches the qube; `qubesdb-rm /l3/` in the qube empties both copies; a new
  write from the qube after that reaches dom0; a watch fires in the qube; `systemctl restart qubes-db`
  in the qube reconnects and keeps the values; the qube shuts down normally (3 s).
- Handler check (scratch, not committed; the repository has no unit-test target): a small driver
  feeds write messages to `handle_vchan_data()` of a dom0-side daemon through the fuzz harness's
  vchan stubs, with ASan and UBSan. It fills to refusal (5,418 entries of 3,000 bytes), checks the
  `QDB_RESP_ERROR` reply and that the refused payload is consumed, then exact fit to 16,777,216
  bytes, one entry over refused, equal-size and shrinking replacement at the limit accepted, growth
  past the limit refused with the old value kept, and reuse after a removal. All pass on the final
  tree.
- Builds: gcc and clang with the daemon's `-Wall -Werror` clean; `-Wall -Wextra` warning count
  unchanged (37 before, 37 after); libFuzzer target builds.
- Proof page: PROOF_URL

## Limits

- Inside the qube, `qubesdb-write` still reports success and the qube's own copy keeps every entry
  (40,000 here); only dom0's copy stops growing. The qube's daemon logs the error replies.
- dom0's daemon logs one line per refused write (34,582 in the flood).
- Not built here: the Windows target (upstream CI builds it). The change uses `size_t`, `sizeof`
  and `qubesdb_search()` only.
- No dom0 out-of-memory or service failure was shown; only the growth of the per-qube process.

## References

- No issue covers this (do not reference QubesOS/qubes-issues#7269; it is about blocking vchans).
- Related open PR: #80 (bounds queued vchan output, a different resource).

## Disclosure facts (for the last line, added by the lane, not the writer)

- Found by our AI-assisted code audit (the model of the original finding lane is not on record); this revision's
  code, commit message and fact sheet by Claude Opus 5.5; reviews by GPT 6.3 Astra (plan, patch,
  shape); builds and the bare-metal run by automation driven by Claude Opus 5.5.
