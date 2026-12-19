# Council REV-1047-BEN-R2-body, round 1 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.pre-council.md: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 31 s |
| reader body.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut body-diff.txt: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 27 s |
| reader body-diff.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |
| cut FACTS-body.md: openai/gpt-6.3-astra | 0 cuts applied, 3 not found | - | - | 37 s |
| reader FACTS-body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.pre-council.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R2-body/round-1/cut-body.pre-council.md` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each read returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"); the first successful read is kept, like `start_time`, so the file is read once per qubesd process." WITH "It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process."
- REPLACE "If the read fails, the value is an empty string and the next read tries again." WITH "A failed read returns an empty string and the next read retries."
- REPLACE "An audit watch on `/sys/hypervisor/guest_type` counted qubesd opening the file 7 times over seven reads of `virt_mode` with the previous head, and once with this branch" WITH "Over seven `virt_mode` reads, an audit watch showed qubesd opened `/sys/hypervisor/guest_type` seven times on the previous head and once on this branch"

### Reader

1. This speeds up block and PCI device listings by reducing repeated calls to libvirt. It builds on Ben's PCI caching work, adds cache invalidation, and changes how block devices look up their attachments.

2. Users running `qvm-block ls` with many devices on one backend get slow listings because qubesd scans running qubes for each device. PCI listings also read the same XML repeatedly.

3. qubesd caches dom0's PCI inventory and node XML for its lifetime, and each running qube's PCI attachments until attach, detach or shutdown. Block devices share one attachment lookup per listing. The PR also adds a read-only `virt_mode` to AdminVM and removes the PVH check.

4. Sharing the block lookup avoids repeated scans without caching domain XML. The PCI inventory cache assumes no PCI hotplug, while invalidating attachments on shutdown accounts for assignments changed while a qube was halted. The text doesn't explain why AdminVM needs `virt_mode` for this change.

5. Can the four failing PCI tests be fixed in the commit that introduces the failures? I'd also check that unassigning a device while it's still attached preserves the correct listing until detach, that failed enumeration doesn't leave stale results, and how much each listing improves.

6. I skimmed these sentences:
   - “Ben asked to omit his two block commits.”
   - “Like `start_time`, it caches the first successful read so qubesd reads the file once per process.”
   - “A failed read returns an empty string and the next read retries.”
   - “Written with AI assistance: Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block commits and their tests (16 Dec); Claude Opus 5.5 wrote the other commits of ours, rebased Ben's two commits, ran the tests and the benchmarks; Claude Opus 5.5 wrote this text; GPT 6.3 Astra reviewed the plan, the patches and the tree's shape, and cut this text; nothing was checked by hand.”

7. Yes. The performance gain needs to justify the added cache state. I'd want the before-and-after timings and evidence that attachment listings stay correct across detach, shutdown and restart.

## body-diff.txt

Cut text: `/srv/lanes/council/REV-1047-BEN-R2-body/round-1/cut-body-diff.txt` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each read returns the mode" WITH "It returns the mode"
- REPLACE "; the first successful read is kept, like `start_time`, so the file is read once per qubesd process." WITH ". Like `start_time`, it caches the first successful read per qubesd process."
- REPLACE "If the read fails, the value is an empty string and the next read tries again." WITH "A failed read returns an empty string and the next read retries."
- REPLACE "An audit watch on `/sys/hypervisor/guest_type` counted qubesd opening the file 7 times over seven reads of `virt_mode` with the previous head, and once with this branch" WITH "For seven `virt_mode` reads, an audit watch counted seven qubesd opens of `/sys/hypervisor/guest_type` on the previous head and one on this branch"

### Reader

1. This adds a read-only `virt_mode` property to dom0 and caches the first successful read for the lifetime of qubesd. If the kernel value is unavailable, the property returns an empty string and tries again on the next request.

2. The previous PR revision reopened `/sys/hypervisor/guest_type` on every property read. The effect on users and the original problem on main are not stated.

3. AdminVM reports `pv` or `pvh` from the kernel, refuses writes, and caches successful reads only.

4. The cache follows the existing `start_time` pattern and cuts seven file opens to one. Retrying failed reads avoids caching an unavailable value.

5. I'd check that the tests cover a failed read followed by a successful one, that subsequent reads use the cache, and that the 36 test errors also occur on main. The new audit log link still points to `PROOF_URL`.

6. “On the same boot, block, PCI and USB listings matched the benchmarked commits' output and took about as long ([logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1b58ab6999c5dc76ea6d018e50a48a06216e18b/proofs/QubesOS__qubes-core-admin__1047-virt-mode/README.md)).”

7. Yes. I'd want to see how the cache and retry behavior were tested, especially since the live PVH boot failed and the suite reports 103 failures and 36 errors.

## FACTS-body.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R2-body/round-1/cut-FACTS-body.md` (0 cuts applied, 3 not found in the text).

### Cuts

- none

### Reader

1. The PR gives AdminVM a read-only `virt_mode` property that reports whether dom0 runs in PV or PVH mode. This revision caches the first successful read so qubesd doesn’t reopen the kernel file on every request.

2. Each request for dom0’s `virt_mode` makes qubesd reopen the same file. No user-visible consequence is stated.

3. AdminVM caches the lowercased mode after a successful read. A failed read returns an empty string and leaves the cache unset so the next request tries again.

4. Dom0’s mode can change only on reboot, which also restarts qubesd. AdminVM already caches `start_time` the same way.

5. I’d check that a failed first read followed by a successful one returns the correct mode, that PVH works as well as PV, and that attempts to set the property still fail.

6. I would have skipped these editorial instructions:
   - “The description as posted is in body.live.md.”
   - “Everything else stays byte for byte.”
   - “Keep the first sentence ("AdminVM gets a read-only `virt_mode`, as Ben asked.") as it is.”
   - “Replace only the second one.”
   - “Write one or two short sentences in the style of the other list items.”
   - “Don't retell the review history.”
   - “Past tense, plain, one sentence.”

7. Yes. The supplied text is a drafting brief rather than the rendered PR body. The seven opens dropping to one supports the caching change, but I’d open the testing section to see whether it also covers recovery after a failed read and PVH dom0.
