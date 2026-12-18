# Council REV-1047-BEN-body, round 3 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.r3.md: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 35 s |
| reader body.r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.r3.md

Cut text: `/srv/lanes/council/REV-1047-BEN-body/round-3/cut-body.r3.md` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "matched the output and listing times of the benchmarked commits" WITH "matched the benchmarked commits' output and took about as long"

### Reader

1. This speeds up block and PCI device listings by reducing repeated libvirt queries. It builds on Ben’s PCI caching work and changes how qubesd keeps track of attachments.

2. Users with many block devices on one backend get slow `qvm-block ls` results because qubesd scans running qubes for each device. PCI listings also read the same device and domain XML repeatedly.

3. Block listings collect all attachments in one pass. qubesd caches PCI device information for its lifetime and attached PCI devices per running qube, invalidating the latter on attach, detach and shutdown. The change also removes the PVH check and gives AdminVM a read-only `virt_mode` based on the running kernel.

4. A single pass avoids repeating the same work for each block device. The PCI cache assumes no hotplug, while attachment invalidation accounts for assignments changed while a qube was halted. The old PVH check could use the wrong mode because configuration can differ from the running mode. Why AdminVM needs the new property is not stated.

5. I’d check whether the four failing tests can be fixed in the commit that introduces the failures. I’d also check attachment accuracy after a failed detach, a shutdown followed by assignment changes, and a partial libvirt read. Does the block listing still report the same frontends? Does the speedup hold for ordinary device counts?

6. I’d have skimmed or skipped these sentences:

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.

7. Yes. I’d want to see how much time the caches save and whether the tests show that listings still reflect actual attachments when assignments change. The visible text gives neither result.
