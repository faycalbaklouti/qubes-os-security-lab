# Council REV-1047-BEN-R3-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.draft.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 37 s |
| reader body.draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.draft.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R3-body/round-1/cut-body.draft.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "For the life of its process, qubesd caches the PCI device list of dom0 and the node XML string of each device, plus the attached PCI devices of each running qube." WITH "qubesd caches dom0's PCI device list and each device's node XML string for its lifetime, plus each running qube's PCI attachments."
- REPLACE "The next listing reads any assignments changed while the qube was halted from libvirt" WITH "The next listing reads from libvirt, including assignments changed while the qube was halted"
- REPLACE "The numbers above are later listings: that benchmark ran one untimed listing and three warm-ups after each restart before the timed runs." WITH "The first table shows later listings, after one untimed listing and three warm-ups per restart."
- REPLACE "The table below comes from a new run on 19 Dec on the same setup with more qubes and a busier host, so compare within one table, not across them." WITH "The 19 Dec run used the same setup with more qubes and a busier host. Compare results only within each table."
- REPLACE "Each block listing builds its own attachment map, and main has no PCI cache, so in those cases the two columns just compare the first listing with later ones." WITH "Each block listing builds its own attachment map. Main has no PCI cache. In those cases the columns compare first and later listings."
- REPLACE "The extra running qubes are standalone HVM qubes without an OS (128 MiB, no net qube) that wait at the firmware screen." WITH "The extra qubes are standalone HVMs without an OS (128 MiB, no net qube), waiting at the firmware screen."
- REPLACE "38 qubes are defined at every count. Counts include dom0 and not the device-model stubdomains." WITH "All runs had 38 defined qubes. Counts include dom0 but exclude device-model stubdomains."
- REPLACE "6 cycles per build (3 per start, two starts per build)" WITH "6 cycles per build (3 per start, two starts)"
- REPLACE "I compared the longest concurrent `qvm-ls` call during attach and detach with idle calls on the same build: idle at most 165 ms on both; during attach and detach at most 3335 ms on main and 3209 ms on this branch." WITH "I compared maximum `qvm-ls` times on each build: at most 165 ms idle on both, and during attach and detach 3335 ms on main and 3209 ms on this branch."
- REPLACE "So this check doesn't show a shorter stall for other clients." WITH "This doesn't show a shorter stall for other clients."

### Reader

1. This speeds up block and PCI device listings by avoiding repeated libvirt XML reads. It also gives AdminVM a read-only `virt_mode` property that reports how dom0 is running.

2. Users with many block devices on one backend get slow `qvm-block ls` output on main. PCI listings also read each device's node XML twice and repeatedly fetch domain XML to find attachments. The impact of the missing AdminVM property is not stated.

3. Block listings collect attachments in one pass. qubesd caches dom0's PCI inventory and node XML for its lifetime, and each running qube's PCI attachments until attach, detach or shutdown. AdminVM caches the first successful read of the kernel's guest type and retries failed reads.

4. PCI hotplug is assumed unsupported, so the inventory can be reused. Invalidating attachments separately lets qubesd pick up changes made while a qube was halted. Skipping PVH qubes would be unreliable because their configured mode can differ from their running mode. Why AdminVM needs `virt_mode` in this PR is not stated.

5. I'd check whether failed or partial listings can leave stale entries, whether attachment changes are reflected after shutdown and restart, and whether the block listing still handles multiple backends correctly. I'd also ask what needs AdminVM's `virt_mode` now that the PVH shortcut is omitted, and whether #855 can be closed or needs to land first.

6. I would have skimmed these sentences:

   > The PCI caching is one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, with Ben as co-author.

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote the first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the other commits and the commit messages of this revision, and ran the tests and benchmarks; Claude Fable 5.1 drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the commit series' shape, and edited this text; nothing was checked by hand.

7. Yes. I'd want to see how much time the caches actually save and whether the live tests cover attachment invalidation. Those results determine whether the extra state is worth maintaining.
