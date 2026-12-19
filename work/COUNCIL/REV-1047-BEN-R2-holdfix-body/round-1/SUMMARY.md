# Council REV-1047-BEN-R2-holdfix-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R2-holdfix-body/round-1/cut-body.md` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This speeds up block and PCI device listings by avoiding repeated libvirt queries. It also gives dom0 a read-only `virt_mode` property that reports its running mode.

2. Users listing many block devices on one backend see `qvm-block ls` slow down because qubesd scans running qubes for each device. PCI listings also read the same XML repeatedly.

3. Block listings look up attachments once per listing. qubesd caches PCI devices and their node XML for its lifetime, and caches each running qube’s PCI attachments until attach, detach or shutdown. It drops the PVH check and reads dom0’s mode from the kernel.

4. PCI hotplug is assumed unsupported, so the device list can persist across requests. Attachments can change, so their cache has a shorter lifetime. The configured virtualization mode can differ from the running mode, making it unsuitable for deciding whether to check attachments.

5. Can the four failing PCI tests be fixed in the commit that breaks them? I’d check that attachment listings reflect changes made while a qube was halted, that an incomplete libvirt result doesn’t persist, and how the new AdminVM property relates to the listing optimization.

6. I would have skimmed these sentences:

   > Ben's "Cache libvirt device nodes" and "Cache PCI devices" are rebased onto main.

   > Ben asked to omit his two block commits.

   > Ben accepts this.

   > Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Fable 5.1 drafted two sentences of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and edited this text; nothing was checked by hand.

7. Yes. I’d want to see how much faster listings get on real hardware, how many devices and running qubes were involved, and whether the attachment tests cover stale cache entries.
