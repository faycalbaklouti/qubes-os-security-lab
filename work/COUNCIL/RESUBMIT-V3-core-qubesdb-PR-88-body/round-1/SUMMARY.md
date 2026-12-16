# Council RESUBMIT-V3-core-qubesdb-PR-88-body, round 1 (prose, QubesOS/qubes-core-qubesdb), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.r1.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 41 s |
| reader body.r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 64 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-qubesdb-PR-88-body/round-1/cut-body.r1.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "dom0 runs one qubesdb daemon per qube, and that daemon keeps every write the qube forwards, with no limit on how much it stores." WITH "Each qube's qubesdb daemon in dom0 stores every forwarded write without a size limit."
- REPLACE "Root in a qube can make this dom0 process use more and more memory just by writing new keys." WITH "Root in a qube can keep growing this process's memory use by adding keys."
- REPLACE "With this change, dom0's daemon refuses a write from the qube if the write would grow its copy of that qube's database past 16 MiB." WITH "dom0's daemon now refuses writes from the qube that would grow its database copy past 16 MiB."
- REPLACE "The size counts each entry plus its value, so entries with empty values also count toward the limit." WITH "The limit counts each entry plus its value, even when the value is empty."
- REPLACE "When a write replaces a value, the old value counts as freed." WITH "Replacing a value frees its old size from the count."
- REPLACE "A refused write is dropped with `discard_data_and_send_error()` and answered with an error, and the connection stays open." WITH "The daemon discards refused writes, returns an error and keeps the connection open."
- REPLACE "Writes from dom0 are never refused, but dom0's own entries count toward the size." WITH "Writes from dom0 always succeed under this limit but count toward it."
- REPLACE "Normal qubes use 1.7 to 11 KB, counted the same way, so the limit is more than 1,000 times that." WITH "By the same measure, normal qubes use 1.7 to 11 KB, less than a thousandth of the limit."
- REPLACE "One limitation: inside the qube, `qubesdb-write` still reports success, and the qube's own copy keeps every entry. Only dom0's copy stops growing." WITH "Only dom0's copy stops growing. Inside the qube, `qubesdb-write` still reports success and the local copy keeps every entry."
- REPLACE "Please check that `qubesdb_write()` and `qubesdb_remove()` are the only places where entries are added or freed, because the size counter depends on that." WITH "Please check that only `qubesdb_write()` and `qubesdb_remove()` add or free entries. The counter depends on it."
- REPLACE "One qube used a build of `main` and one used this branch, both inside the qube and as dom0's daemon for it." WITH "One qube ran `main`, the other this branch, each with the matching daemon in dom0."
- REPLACE "Before and after the flood, normal use behaved the same on both builds:" WITH "Both builds behaved alike before and after the flood:"
- REPLACE "I did not build the Windows target, and I did not show a dom0 out-of-memory failure." WITH "I neither built the Windows target nor demonstrated a dom0 out-of-memory failure."
- REPLACE "Each line starts with the build the qube ran. The proof page has the log with the qube names." WITH "Build labels replace qube names here. The proof page has the original log."

### Reader

1. This bounds how much memory a qube can consume in dom0 through QubesDB writes. Once the database reaches the limit, dom0 rejects further growth, but the qube keeps its own copy and still sees successful writes.

2. Root in a qube can make its QubesDB daemon in dom0 consume unbounded memory by continually adding keys. This puts dom0's memory at risk.

3. The daemon caps the database copy in dom0 at 16 MiB for writes from the qube. It counts entries and values, credits replaced values, and rejects writes exceeding the limit without disconnecting. Writes from dom0 remain unrestricted but count toward the limit.

4. Counting entries prevents empty values from escaping the limit. The reported usage of normal qubes leaves ample headroom. Why 16 MiB specifically, and why silent divergence between the two copies is acceptable, are not stated.

5. I'd check that every insertion, replacement and removal updates the counter correctly, including failed writes and bulk removals. Can a qube resume writing after freeing space? What happens when the two copies reconnect or resynchronize after diverging?

6. “The counter depends on it.”

   “Written with AI assistance: AI models found the problem, wrote the patch and this text, and ran the builds and the bare-metal tests.”

   “No step was checked by hand.”

7. Yes. I'd want to see whether dom0's actual memory use levels off, whether writes resume after removals, and how the normal usage figures were measured.
