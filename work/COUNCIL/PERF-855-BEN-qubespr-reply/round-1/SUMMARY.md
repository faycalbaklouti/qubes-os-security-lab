# Council PERF-855-BEN-qubespr-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.pre-council.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 60 s |
| reader reply.pre-council.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 57 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.pre-council.md

Cut text: `/srv/lanes/council/PERF-855-BEN-qubespr-reply/round-1/cut-reply.pre-council.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Answering both of Ben's comments of 17 Dec, on" WITH "Ben's 17 Dec comments on"
- REPLACE "I had to rebase because main changed pci.py and the EXPERIMENTAL commit sat between your two PCI commits." WITH "The rebase was needed because main changed pci.py and the EXPERIMENTAL commit separated your PCI commits."
- REPLACE "The new ids carry no signature, and I don't sign commits I didn't write." WITH "The rebased commits are unsigned. I don't sign others' commits."
- REPLACE "The PR stays a draft until then, and maintainers can edit it." WITH "Until then, maintainers can edit this draft PR."
- REPLACE "However, our PCI commit drops the PVH check itself." WITH "Our PCI commit drops the PVH check."
- REPLACE "`virt_mode` is the configured mode, not the mode the qube runs in" WITH "`virt_mode` is the configured mode, not the running mode"
- REPLACE "Before a detach, qubesd asks you to unassign the device first" WITH "Before detaching, qubesd requires unassignment"
- REPLACE "I checked this on R4.4. With only your commits," WITH "On R4.4 with only your commits,"
- REPLACE "Nothing in this PR reads dom0's `virt_mode` any more, but I kept the property because you asked for it." WITH "This PR no longer reads dom0's `virt_mode`, but keeps it at your request."
- REPLACE "After a qubesd restart the caches start empty, and the first listing fills them." WITH "After qubesd restarts, the first listing fills the empty caches."
- REPLACE "On R4.4, `qvm-pci ls` gave the same output before a restart and in the first two listings after it." WITH "On R4.4, the first two `qvm-pci ls` results after restart matched the last one before it."
- REPLACE "A list is cached only once it is complete." WITH "Only complete lists are cached."
- DELETE "The PCI part is answered above."
- REPLACE "A block listing now takes one attachment map from the existing `get_device_attachments()` pass and shares it among the listed devices, so nothing is kept between listings." WITH "Each block listing shares one `get_device_attachments()` map across devices and discards it afterward."
- REPLACE "A block cache between listings would only save that one pass. Here that is about 4 ms" WITH "Caching between listings would save only that pass: about 4 ms"
- REPLACE "The table is in the PR description, under Testing and verification." WITH "The PR description has the table under Testing and verification."
- REPLACE "I ran it on R4.4 with 50 block devices on 50 separate USB devices in sys-usb, and 23 PCI devices." WITH "I used 50 block devices on 50 separate USB devices in sys-usb and 23 PCI devices."
- REPLACE "These are medians of 40 runs per arm on a nested R4.4 system, so times on hardware can differ." WITH "These are medians of 40 runs per arm on nested R4.4. Hardware timings may differ."
- REPLACE "The method and every sample are here: PROOF_URL" WITH "Method and all samples: PROOF_URL"
- REPLACE "That is separate work, as you asked, so it isn't in this PR." WITH "As requested, that's separate from this PR."

### Reader

1. This replies to Ben’s review of #855, which speeds up listing PCI and block devices. It explains which of his commits survived the rebase, why the PCI mode check was removed, and which caching decisions still need agreement.

2. Users wait for `qvm-block ls` and `qvm-pci ls` to enumerate devices. Ben’s PCI changes also introduce two regressions: listing dom0’s attachments raises `AttributeError`, and a running qube can lose sight of an attached PCI device after unassignment, preventing detachment. The latter works on main.

3. The PR restores Ben’s PCI caches, invalidates the attachment cache on attach, detach and shutdown, and removes the PVH check. It adds a read-only `virt_mode` property to AdminVM. Block devices share one attachment map per listing. On nested R4.4, median block listing time fell from 1326 to 383 ms and PCI listing time from 946 to 734 ms.

4. The configured virtualization mode can change after unassignment while the running mode stays the same. Checking it can therefore hide an attached device, and the check saves only one XML read per qube start. PCI caching relies on qubesd events because libvirt’s Xen driver doesn’t report device changes. Keeping block attachments cached between listings would save about 4 ms of a 59 ms call.

5. I’d ask Ben to fold the PCI fix into his commit so the four tests pass at every commit, and confirm who will sign the rebased commits. I’d ask Marek whether stale results after changes outside qubesd are acceptable. I’d also check whether AdminVM still needs the new property, how failed attach or detach operations affect the cache, and where the benchmark samples are. `PROOF_URL` is still a placeholder.

6. I would have skimmed or skipped these sentences:
   - “Ben's 17 Dec comments on [the fork PR](https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975) and on [#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899).”
   - “The rebase was needed because main changed pci.py and the EXPERIMENTAL commit separated your PCI commits.”
   - “Otherwise your diffs are unchanged.”
   - “I don't sign others' commits.”
   - “Until then, maintainers can edit this draft PR.”
   - “Your PCI caches are back.”
   - “Hardware timings may differ.”
   - “The commit messages no longer carry numbers or R4.3 runs.”
   - “Written with AI assistance (code by Claude Opus 5.5 and Claude Fable 5.1, reviewed by GPT 6.3 Astra; this reply drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. Yes. I’d open it in the PR description to check the benchmark setup, whether the PCI timings include cold and warm caches, and whether the tests cover unassignment followed by detach and assignment changes while halted. The reply gives the headline results, but I’d want those details before merging.
