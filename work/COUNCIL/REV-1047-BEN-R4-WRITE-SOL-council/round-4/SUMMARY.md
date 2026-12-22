# Council REV-1047-BEN-R4-WRITE-SOL-council, round 4 (reply, QubesOS/qubes-core-admin), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.final.md: ai-gateway/gemini/gemini-4-neon | 4 cuts applied, 0 not found | - | - | 219 s |
| reader reply.final.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 141 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.final.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R4-WRITE-SOL-council/round-4/cut-reply.final.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE "builds one attachment map per block listing, so "
- DELETE "In the same-boot comparison, "
- DELETE "The PCI listing uses cached device and attachment lists."
- DELETE "stacked cleanly and "

### Reader

1. This is a follow-up benchmark and profiling comment on PR #1047 answering earlier questions about scaling to 30 qubes, PVH versus HVM effects, and a 3.2 s concurrent `qvm-ls` outlier (which it attributes to 22 firmware-only SeaBIOS qubes in the earlier run). It reports updated latency medians showing that #1047's single attachment map cuts `XMLDesc` calls and `qubesd` event-loop stalls during block attach, separates #1047's gains from companion PRs, and notes that synchronous libvirt calls and the availability scan still block the loop. Because `qvm-usb attach` and GUI responsiveness were not tested and synchronous libvirt calls remain, it asks whether to keep or drop `Fixes QubesOS/qubes-issues#9902`.

2. What goes wrong today is only shown through `main` benchmark and profile numbers at 30 running qubes: `qubesd` makes 1,514 `XMLDesc` calls and stalls its event loop for about 800 ms during block attach, leading to slow medians for warm `qvm-block ls` (2,938 ms), warm `qvm-pci ls` (1,003 ms), `qvm-ls` during block attach/detach (847 ms / 918 ms), and `qubesd` restart (1,346 ms), while the availability scan and synchronous `attachDevice`/`detachDevice` calls also block the loop. For whom this goes wrong in practice, and what user-visible problem `QubesOS/qubes-issues#9902` describes, is not stated.

3. Mostly not stated beyond mentioning a "single attachment map" that cuts `XMLDesc` calls from 1,514 to 64 in the attach profile (and noting that neither build checks `virt_mode`, while the availability scan and synchronous `attachDevice`/`detachDevice` calls stay in place). The text does not say how the attachment map is constructed or invalidated, which modules or device types it touches, or why #1047 alone cuts median `qubesd` restart time from 1,346 ms to 778 ms.

4. Not stated.

5. Before merging, I would check or ask:
- Ask for the actual URL to the benchmark scripts, samples, and profiles, since the link currently points to a literal `PROOF_URL` placeholder (and flag the uncapitalized sentence start on "ten qubes..." in paragraph 2 and the stray double space in paragraph 4).
- Check `QubesOS/qubes-issues#9902` and likely ask to drop the closing keyword rather than keeping `Fixes`, since synchronous `attachDevice`/`detachDevice` and the availability scan still block the `qubesd` event loop and neither `qvm-usb attach` nor GUI responsiveness was tested.
- Review the actual diff and test coverage (neither is covered here), especially how the single attachment map handles concurrent attach/detach and domain lifecycle races, and why #1047 alone cuts `qubesd` restart time from 1,346 ms to 778 ms.
- Check why the attach profile still makes 64 `XMLDesc` calls across 30 running qubes, ask for the detach profile as well (since the earlier peak was in `detachDevice`), and check how long the availability scan and synchronous `attachDevice`/`detachDevice` calls block by themselves.
- Check the benchmark methodology and environment: sample spread across the six probes, total attach/detach durations (to confirm starting `qvm-ls` at 100 ms overlapped the active work rather than only the tail on #1047), whether "all six probes per build and operation overlapped" means each probe overlapped its own block operation rather than other probes, how many vCPUs the nested host had when SeaBIOS qubes took 14-15% each, and what exact build "nested Qubes OS 4.4.1 Rdevel" refers to.

6.
- "The 30 included 27 PVH qubes, `sys-net` and `sys-usb` as HVMs, and dom0."
- "A background thread looped `qvm-ls --raw-list` across attach, detach and the pauses between them."
- "ten qubes waiting at SeaBIOS each used 14-15% of one vCPU."
- "With ten booted HVM qubes in place of ten PVH qubes, the warm block listing median on `main` was only 7.5% higher."
- "In the new run `qvm-ls` started 100 ms after each block operation began."
- "All six probes per build and operation overlapped."
- "#1046, #1049, #1050 and #1051 cut median `qubesd` restart time from 778 ms on #1047 alone to 658 ms (1,346 ms on `main`)."
- "Adding client `main` and QubesOS/qubes-core-admin-client#541 made no clear difference to one-shot `qvm-ls`."
- "Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by GPT 6.2 Sol, reviewed by Gemini 4 Neon)."

7. There is no "Testing and verification" section (or any collapsed section) in this text. I would want to open the linked "Benchmark scripts, samples and profiles" page to inspect the raw six-probe distributions, attach/detach durations, and the `qubesd` profile behind the 64 `XMLDesc` calls and 75 ms stall, except that link is currently an unfilled `PROOF_URL` placeholder.
