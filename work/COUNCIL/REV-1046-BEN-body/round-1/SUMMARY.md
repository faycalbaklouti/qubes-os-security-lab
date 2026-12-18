# Council REV-1046-BEN-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/REV-1046-BEN-body/round-1/cut-body.pre-council.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both releases ran nested in QEMU/KVM, with packages built with the repository's spec, in interleaved sessions." WITH "Both releases ran interleaved in nested QEMU/KVM sessions using packages built from the repository's spec."
- REPLACE "I loaded qubes.xml copies offline, in a new process per run, with the same two arms: on bare metal for R4.3 and nested for R4.4." WITH "I loaded qubes.xml copies offline in a fresh process per run with the same builds, on bare metal for R4.3 and nested for R4.4."
- REPLACE "The machines and the qubes.xml copies differ between the releases, so compare the two columns of one release." WITH "Compare only within each release, since the machines and qubes.xml copies differ."
- REPLACE "With 316 qubes there, the medians of single sessions varied from 25355 to 26386 ms as the load of the host changed." WITH "With 316 qubes, session medians ranged from 25355 to 26386 ms as host load changed."
- REPLACE "A restart takes about 26 s there because the block extension asks libvirt whether each qube is running, once for every qube, 100,489 calls per load." WITH "Restarts take about 26 s because the block extension checks every qube's running state through libvirt for each qube (100,489 calls per load)."
- REPLACE "main caches that answer, and this PR doesn't touch it." WITH "main caches that answer with or without this PR."

### Reader

1. Loading `qubes.xml` repeatedly sorts the entire qube collection just to look up individual qubes. This change avoids those sorts where the order can't affect the result.

2. Users with many qubes experience slow configuration loads. Every Admin API call also pays the sorting cost for source and destination lookups.

3. Name lookups and membership checks scan the dictionary directly. Iteration, UUID lookups and qube object lookups retain their existing order.

4. Names are unique, and membership checks only need a yes or no. UUIDs can be duplicated, so changing the lookup order could change which qube is returned.

5. I'd check that name uniqueness holds during loading and renaming, that duplicate UUIDs still resolve to the same qube, and how much wall-clock time the change saves on bare metal.

6. I would skim these sentences:
   - “The loader makes about ten lookups per qube, including dom0 for the default guivm and audiovm.”
   - “Asked for in https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the code, the tests and this text and ran the benchmarks and the tests, GPT 6.3 Astra reviewed the plan and the tree's shape and cut this text, and nothing was checked by hand.”

7. Yes. The comparison counts explain where the work goes, but I want to see the actual before-and-after load times and whether the tests cover lookup semantics.
