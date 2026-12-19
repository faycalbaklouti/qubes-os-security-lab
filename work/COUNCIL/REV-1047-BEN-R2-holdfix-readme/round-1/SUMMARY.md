# Council REV-1047-BEN-R2-holdfix-readme, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut proof-README.md: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 17 s |
| reader proof-README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## proof-README.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R2-holdfix-readme/round-1/cut-proof-README.md` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This revision of #1047 caches dom0's `virt_mode` in `AdminVM`. On a live PV dom0, seven property reads opened the sysfs file once instead of seven times, with the same results.

2. On the previous PR head, qubesd reopens `/sys/hypervisor/guest_type` every time a client reads dom0's `virt_mode`. No user-visible failure or noticeable slowdown is stated.

3. `AdminVM` saves the first successful read and returns it on subsequent accesses. A failed read returns an empty string and leaves the next access free to try again.

4. dom0's virtualization mode cannot change during a boot. qubesd has one `AdminVM` instance and restarts on reboot, so the cached value stays valid. `start_time` already uses a similar approach.

5. I'd check that a failed read followed by a successful one is covered by a test. I'd also ask how the 139 failing test IDs relate to the 103 reported failures, and whether the four PCI failures in the intermediate commit can be avoided.

6. I would have skimmed these sentences:

   > Ben's "Cache libvirt device nodes" matches his fe4b39ea from #855 by author, date, message and patch-id ([series check](results/unit/series-check.txt)).

   > They were installed in turn on one boot (`43e42b45`), and the stock package was restored after each arm ([SWAP.log](results/live/SWAP.log)).

   > The scene had three loop devices in sys-net and one test qube with one of them attached ([scene.sh](method/scene.sh)).

   > Written with AI assistance: Claude Opus 5.5 wrote the cache, the tests, the commit messages, the lab scripts and this page, and ran the tests and the lab; GPT 6.3 Astra reviewed the plan, the patch (two rounds) and the final tree's shape.

   > Claude Fable 5.1 drafted two sentences of the PR description and the review reply, Claude Opus 5.5 wrote the rest of the PR description, and GPT 6.3 Astra edited the PR description and the reply.

7. There's no “Testing and verification” fold on this page. I'd open it on the PR to check the file-open count, the failed-read behavior and the limits of the live PVH coverage.
