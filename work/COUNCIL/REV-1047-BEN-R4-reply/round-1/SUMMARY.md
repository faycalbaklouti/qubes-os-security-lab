# Council REV-1047-BEN-R4-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.draft.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 42 s |
| reader reply.draft.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut README.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 35 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 48 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.draft.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R4-reply/round-1/cut-reply.draft.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "All tables, scripts and samples are here: PROOF_URL" WITH "Tables, scripts and samples: PROOF_URL"
- REPLACE "No. Block and PCI listings don't read `virt_mode`, and neither do block attach and detach. Of the operations I checked, only PCI attach does." WITH "No. Of the operations I checked, only PCI attach reads `virt_mode`. Block and PCI listings and block attach and detach don't."
- REPLACE "Each one used about 15% CPU at the SeaBIOS screen, and 22 of them shared 8 vCPUs." WITH "22 shared 8 vCPUs, each using about 15% CPU at the SeaBIOS screen."
- REPLACE "A background thread ran `qvm-ls --raw-list` in a loop during three `qvm-block attach` and `detach` cycles, and 3.2 s was its longest call." WITH "A background thread looped over `qvm-ls --raw-list` during three `qvm-block attach` and `detach` cycles. Its longest call took 3.2 s."
- REPLACE "That run kept no timestamps, but the summed call durations suggest that every call over 1 s on this branch overlapped a detach." WITH "There were no timestamps, but summed call durations suggest every call over 1 s on this branch overlapped a detach."
- REPLACE "With 30 running qubes, the medians in ms are (ranges on the proof page):" WITH "Medians in ms for 30 running qubes (ranges on the proof page):"
- REPLACE "qubesd answers `qvm-ls` itself in 1-3 ms, but its event loop is busy with two other steps. First, the client lists every block device of sys-usb to resolve one port, which takes 50-90 ms on this branch instead of about 800 ms. Second, the block extension calls libvirt's `attachDevice()` and `detachDevice()` synchronously, so qubesd answers nothing until they return." WITH "qubesd answers `qvm-ls` itself in 1-3 ms. Listing all sys-usb block devices to resolve one port occupies its event loop for 50-90 ms on this branch instead of about 800 ms. The block extension's synchronous libvirt calls `attachDevice()` and `detachDevice()` block all replies until they return."
- REPLACE "They merge onto this branch without conflicts. Together, #1046, #1049, #1050 and #1051 mostly shorten the qubesd restart, the last row above." WITH "The four PRs in the table merge cleanly onto this branch and together mostly shorten qubesd restarts."

### Reader

1. The reply reports performance measurements with more PVH qubes and checks how block device operations affect other qubesd clients. It also asks whether the improvement is enough to close #9902.

2. Users running `qvm-ls` during block attach or detach wait for qubesd to finish processing device operations. On main, the median wait rises from 157 ms to 847 ms during attach and 918 ms during detach.

3. It reduces the time qubesd spends listing block devices to resolve a port from about 800 ms to 50–90 ms. The synchronous libvirt calls still block other requests. The implementation itself is not stated.

4. Device enumeration accounts for most of the measured delay. Why this particular implementation was chosen is not stated.

5. I'd check whether #9902 concerns block devices, USB passthrough, or GUI responsiveness before deciding whether to close it. I'd also check the latency ranges, especially during detach, and whether the improvement holds on real hardware.

6. I would have skimmed or skipped:

   - “Yes, it did.”
   - “22 shared 8 vCPUs, each using about 15% CPU at the SeaBIOS screen.”
   - “There were no timestamps, but summed call durations suggest every call over 1 s on this branch overlapped a detach.”
   - “During block attach, the median `qvm-ls` time fell from 847 to 213 ms.”
   - “Written with AI assistance (benchmarks and qubesd profiling by Gemini 4 Neon, reply and proof page by Claude Opus 5.5, reviewed by GPT 6.3 Astra).”

7. There is no “Testing and verification” fold in this reply. I'd open the proof page for the latency ranges and individual samples, but `PROOF_URL` is still a placeholder.

## README.md

Cut text: `/srv/lanes/council/REV-1047-BEN-R4-reply/round-1/cut-README.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These measurements answer ben-grande's three questions of 19 Dec on" WITH "Ben-grande asked on 19 Dec in"
- DELETE "The short answers: "
- REPLACE "With `qvm-ls` started 100 ms after `qvm-block attach`, `qvm-ls` takes 213 ms on #1047 against 847 ms on main." WITH "Started 100 ms after `qvm-block attach`, `qvm-ls` takes 213 ms on #1047 versus 847 ms on main."
- REPLACE "In `qubes/ext/block.py` it doesn't occur at all." WITH "It's absent from `qubes/ext/block.py`."
- REPLACE "Each arm and level has 20 first listings after a qubesd restart, the "creating cache" columns. It also has 40 later listings, the "with cache" columns." WITH "Each arm and level has 20 first listings after a qubesd restart (creating cache) and 40 later listings (with cache)."
- DELETE "To find out why, "
- REPLACE "Adding up the probe durations against the attach, detach and pause times places each long call, so the placement is derived, not observed." WITH "The overlap is inferred from summed probe durations and the attach, detach and pause times, not observed."
- REPLACE "This time the second command is started separately for each operation, as Ben suggested:" WITH "As Ben suggested, each operation gets a separate probe:"
- REPLACE "In every one of the 6 attaches and 6 detaches per arm and command," WITH "In all 6 attaches and 6 detaches per arm and command,"
- REPLACE "qubesd was instrumented in process. It logged the duration of every Admin API call and every libvirt call that reads domain XML or attaches or detaches a device." WITH "In-process instrumentation timed every Admin API call and every libvirt call that reads domain XML or attaches or detaches a device."
- DELETE "The four PRs (#1046, #1049, #1050, #1051) merge onto #1047 without conflicts."

### Reader

1. This is a follow-up to Ben’s questions about #1047. It measures how device listing scales with mostly PVH qubes, how long `qvm-ls` waits during block attach and detach, and whether the other performance PRs help.

2. Users with many running qubes and block devices wait several seconds for device listings. During attach or detach, qubesd also stalls unrelated requests, including `qvm-ls`, while it enumerates devices and waits for libvirt.

3. #1047 reduces repeated reads of domain XML, cutting the number of `XMLDesc` calls during attach from 1,514 to 64 and during detach from 1,504 to 33. It leaves the synchronous libvirt attach and detach calls unchanged.

4. Device enumeration accounts for most of the measured delay. `admin.vm.List` itself takes only a few milliseconds, so speeding it up wouldn't address the wait. The reason for choosing this particular caching design isn't stated.

5. I'd check that cached device information stays correct after attach, detach, hotplug and qube shutdown. I'd also want a bare-metal comparison before generalizing the timings. The opening attributes the December 19 slowdown to CPU contention more confidently than the later evidence warrants.

6. I skimmed these sentences:

   > The stock packages were back at the end, with `rpm -V` showing only `/var/run/qubes`.

   > The medians of those peaks per attach were 924 / 269 / 261 / 291 ms (A / B / C / D) and per detach 958 / 304 / 286 / 267 ms.

   > Written with AI assistance: Gemini 4 Neon read the code, wrote the benchmark scripts, built the packages, ran every measurement and the qubesd profiling; Claude Opus 5.5 checked the key numbers against the raw data, placed the 19 Dec calls and grepped both commits for `virt_mode`, and wrote this page and the reply; GPT 6.3 Astra reviewed the plan and the reply; nothing was checked by hand.

7. There's no collapsed “Testing and verification” section here. I'd open one on the PR to check the correctness tests and whether the performance improvement holds on real hardware. This page already gives me the nested benchmark results.
