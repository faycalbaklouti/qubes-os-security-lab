# EXP-U57: independent check of the numbers we posted on QubesOS/qubes-issues#11369

Most posted results hold, but one doesn't. On the same Xeon E-2386G, the HWP `performance` preset doesn't close the cross-core frequency channel: a receiver that sleeps between short reads still decoded 59 to 64 of 64 bits at 5 bit/s in nine runs. Our comment says `performance` "closes it" because the first measurements used a receiver that keeps its core busy through a 150 ms window per bit, which gets 34 of 64 there. I rebuilt that receiver from the first record's source and reproduced its 34 of 64.

The lock-hardening figures can't be confirmed or refuted with these boots. Against a fresh stock boot, lock hardening was again 1.2% slower on the one-thread loop, but a stock boot that had been up 21 hours with another test's idle qube was as slow. Xen 4.22 (qubes-vmm-xen `main`) has no lazy FPU at all, so the FPU item applies to R4.3 only. A corrected comment text, a proof folder and a fix of the first record are prepared, and an in-place edit item is queued (details below).

## Verdict table

| Item | Posted (comment 7690500383) | Measured here (perf3bm, bare metal, KSM off) | Verdict |
|---|---|---|---|
| Lazy FPU, eager forced off, covert | 64/64 at 20 bit/s, 61/64 at 200 bit/s | 64/64 at 20 bit/s (4 runs); 60 and 62/64 at 200 bit/s with a sender that stays runnable (the first record's design); 18 and 38/64 with a sender that sleeps for a 0 | confirmed |
| Lazy FPU, passive AVX2 and SHA-512 | 20/20 each, 0 false positives | 20/20 each on two boots, 0 false positives | confirmed |
| Lazy FPU with PKRU in XCR0 | leaks with `XCR0=0x2e7` | `XCR0=0x2e7` in all 18 runs; source: `xstate.c:978-979`, `i387.c:222-237`, `xstate.h:125-135` | confirmed |
| Eager FPU on (stock) | 0 of 674.9M reads | 0 of 7,954,615,477 reads (18 runs, two stock boots) | confirmed |
| Eager FPU cost | ~0% | no consistent difference (hypercall loops, qrexec, 1 GiB transfers, qube starts, AVX on a shared core) | confirmed |
| Eager FPU default off on AMD family 25 and non-family-6 Intel | nested boots | source `spec_ctrl.c:964-1035` (nested boots not repeated) | confirmed by source |
| R4.4 | not stated (the issue body lists `main 9b0525d`) | Xen 4.22.0 has no lazy FPU (upstream 70a6abd2cd17), and `spec-ctrl=eager-fpu=` is an invalid value there | new fact: R4.4 not affected |
| HWP stock (EPP 128) | +359 MHz, 64/64 at 5 bit/s (host A) | first record's receiver 63 and 62/64; mine 63-64/64 in 12 runs (host B, HDC on) | confirmed |
| `cpufreq=hwp:hdc=no` alone | still 64/64 | first record's receiver 64 and 59/64; mine 63-64/64 (6 runs); turbo off 62-64/64 | confirmed |
| `xenpm set-cpufreq-cppc performance` | -3.0 MHz 35/64, -6.8 MHz 33/64, "closes it" | first record's receiver 34/64 twice (matches); mine 59-64/64 in 9 runs, busy-minus-idle clock gap 344 to 1126 MHz | refuted as a way to close the channel |
| `desired:35` | +5.8 MHz 32/64 | first record's receiver 28 and 29/64; mine 25-33/64 in 8 runs, 42/64 in 1 | confirmed for both receivers, one value |
| Lock hardening, one thread | +1.2% (+31 ns) | 2515.9 ns: +30.8 ns (1.2%) against the fresh stock boot b5 (2485.1), +1.0 ns against s0 (2514.9; up 21 h with another test's idle qube); `performance` preset: 2510.3 against 2475.4 and 2511.1 | not separable: reproduced against the fresh boot, but the two stock boots differ by as much |
| Lock hardening, four threads | +1.4% (+8 ns) | stock HWP: fastest run 627.5, between b5 (627.7) and s0 (618.6, which gives +1.4%); `performance` preset: 2.7 to 2.9% slower than both stock boots | not separable with stock HWP; larger under the `performance` preset |
| Lock hardening, qrexec and qube starts | within spread | within the range of the two stock boots | confirmed |
| Leaf 0x1F | nested 4.19.6 boot omits it; one runqueue | source: 4.19.6 and 4.22.0 read leaf 0xB only; `xen-cpuid -p` can't list basic leaves above 0xd (`CPUID_GUEST_NR_BASIC`) | confirmed by source; the nested observation isn't evidence |

Every difference from the posted comment:
1. `performance` doesn't close the frequency channel (receiver-dependent); the comment says it does.
2. The lock-hardening figures each reproduce against one stock boot (one thread against the fresh b5, four threads against the older s0), but the two stock boots differ by as much, so they can't be stated as a measured cost; four threads under `performance` is 2.7 to 2.9%. The comment and the README now give both stock boots and why they differ (s0: 21 h uptime, another test's idle qube).
3. The nested `xen-cpuid -p` gap and the single Credit2 runqueue don't show anything about leaf 0x1F (policy size limit; runqueues follow sockets, CPU counts and siblings). The source shows it.
4. The comment's shared-L3 result as a "lower bound" for E-core L2 is an unsupported inference; not re-measured, dropped from the corrected text.
5. The comment's explanation of slow stock lock runs ("HWP clock dips") is unverified; my stock runs under the `performance` preset had sd 2.5 ns against 83.8 ns under stock HWP, which fits it but doesn't prove it. Dropped.
6. New: Xen 4.22 (R4.4 branch) has no lazy FPU; the family-6 Atom and Knights models listed in `should_use_eager_fpu()` also get lazy FPU by default on R4.3.
7. The first record's b2-style evidence for HDC state needs `loglvl=all`; my `hdc=no` boot lacked it (the option parsed without a warning; the first record's boot with `loglvl=all` printed `HDC supported, disabled`).

Needs hardware we don't have: bare-metal AMD Zen (lazy FPU is the default there on R4.3.2; signal and cost there are unmeasured) and an Intel 12th to 15th generation hybrid CPU (E-core L2 clusters; also open whether its leaf 0x1F reports a module level at all, since Linux takes the L2 cluster from leaf 4).

## Correction prepared and queued

`correction/comment.md` replaces our comment 7690500383 in place. It opens with the frequency result and one three-row table for both receivers, then gives the FPU, Xen version, lock-hardening and topology results with their limits; three folds hold the verbatim per-run output. `correction/CLAIMS.md` maps every visible claim to the fold line or source line that shows it. The comment links the proof folder `proof-for-publish/QubesOS__qubes-issues__11369-recheck/` (`PROOF_URL`). `tracker-fix/tracker-fix.diff` corrects the first record's README and its row in the proofs index; `git apply --check` passes on tracker `64899a4` (06:49Z).

Council `EXP-U57-comment-7690500383-edit`: `PLAN.md`, then the rounds below, each folder with `SUMMARY.md` and `RESPONSES.md`.

| Round | Kind | Critics with a valid review | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (in the Fable 5.2 slot) | blocking, 10 points; all three chose the in-place edit |
| 2 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Fable slot answered empty, here and in every later round) | blocking, 7 points |
| 3 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 5 points |
| 4 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; wording points applied |
| 5 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; all three named a four-thread sentence that could be read as false (the slowest run and the mean were above both stock boots), fixed |
| 6 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; two fold sentences fixed ("only with `loglvl=all`" was too exclusive; three turbo-off runs weren't marked as outside the table) |
| 7 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; three fold and count facts fixed (the 150 ms receiver ran on s0 and b2 only; b2 had three more runs with turbo off; "the gap" meant the 30.8 ns one) |
| 8 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, all three "ready"; afterwards I found that the two stock boots differed (s0 up 21 h with another test's idle qube, the others fresh), which the lock-hardening sentences left out, and rewrote them |
| 9 | text | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean; all three agreed with the both-boots wording; the visible text didn't say the lock-hardened boot was fresh too, added |
| 10 | text (final) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | clean, all three "ready"; `comment.md` is this round's input byte for byte (sha256 `dbf22e30...`) |

I ran rounds past the skill's four because clean rounds still found sentences that could be read as wrong (rounds 5 to 7), and after round 8 I found the lock-hardening context myself; EXP-U35-F07 and EXP-11352-ORDER also ran more rounds. The text queued is the last round's bytes.

Queue item `JUDGE-QUEUE/items/EXP-U57-comment-7690500383-edit.json` (queued 07:10 UTC; planned sha256 `dbf22e30...`, proof README `fb4a19de...`, tracker fix `b370ac62...`), kind `comment-edit` with subkind `edit-in-place`, as EXP-11352-ORDER used. Its writer condition follows EXP-11352-ORDER: the texts are Claude Opus 5.5's, and the 14 Dec rule names Fable 5.2 first, so the default is a Fable rewrite (path F) unless the user accepts the Opus texts in words (path O). On path O the judge applies the tracker fix, publishes the proof folder, checks the hashes, runs one council round on the text with the permalink filled in, checks the disclosure and the thread, edits the comment, and closes the superseded TIGHTEN-POSTS r01 rewrite.

## Issue body

Our issue body (not part of this item) still lists `main 9b0525d` for the lazy-FPU item and says only `CR4.PKE=0` guests leak. The unqueued rework draft in RESUBMIT-ISSUES-qi-3 says `xenpm set-cpufreq-cppc performance` "removes the signal", which this lane refutes. The corrected facts for that rework are in `issue-body-handoff.md`. A second, uncoordinated body edit would risk a conflicting submission, so I didn't queue one.

## Follow-ups (not queued)

- The first record's page and its proofs-index row keep two statements this lane doesn't support: the shared-L3 result as a "lower bound" for E-core L2, and lock hardening as a "~0.5-1.2% cost". The tracker fix adds a note at the top of the page that points to the re-check and gives the lock-hardening caveat. The page is Gemini 4 Neon's text and needs the Fable rewrite the DOCS-REFRESH lane does, which should drop the inference and state the lock-hardening figures with the caveat.
- The issue-body rework (RESUBMIT-ISSUES-qi-3) should take its facts from `issue-body-handoff.md` (updated to the final counts).

## Duplicate check

`docs/submissions.md` (tracker `41328e4c`), JUDGE-QUEUE items, claimed, done and held, and the GitHub snapshot (`taken_at` 2026-12-15T01:32:40Z, checked again at 05:46:22Z and 06:50:20Z) show for #11369: our issue, our comment 7690500383 (posted by JQ-11369 from EXP-11369-proof-comment, done), and TIGHTEN-POSTS-20261214-r01-QubesOS-qubes-issues-11369-c7690500383 (a rewrite of the same comment). That item has `held/<id>.md` since 2026-12-14T16:01Z ("Superseded ... Never apply this draft"), so executors skip it, but its `items/` JSON was repointed at 20:48Z to the TIGHTEN-COMMENTS r01 text. That text still says "`xenpm set-cpufreq-cppc performance` and a fixed `desired` value each left the receiver with 32 to 35 of 64 bits right", which this lane refutes for `performance`, so it must not be released from hold. No other item corrects the frequency claim. The snapshot shows one comment (ours, never edited) and an empty timeline. This item replaces the held r01 rewrite, so that item must be closed when this one is applied.

## Hosts and cleanup

- perf3bm (bare metal, Xeon E-2386G, KSM off on every boot): stock boot `3b9fd373` (up 21 h when I started), then one-shot boots through GRUB `next_entry` and `/boot/grub2/custom.cfg`: b1 `spec-ctrl=eager-fpu=0` (`874d3696`), b2 `cpufreq=hwp:verbose,hdc=no` (`d3c6fe00`), b3 `spec-ctrl=lock-harden` (`26c1e968`), b4 `spec-ctrl=eager-fpu=0` (`4e216aac`), b5 stock (`7824a2b8`). I held `/root/e2e/LOCK` from 03:10:27 to 04:31:50 UTC (re-taken after each reboot); every step has a START, REBOOT or END line in `/root/e2e/SWAP.log`. No dom0 package was changed, and `LOCK.display` wasn't needed.
- Two slips, both recorded in SWAP.log: the START lines of 03:39, 03:52, 04:03, 04:11 and 04:18 quote the lane host's boot_id (`e8ad5338`; a `$(...)` in the note expanded on aws2), and a NOTE line at 04:19:32 lists the real ones. On the last boot my lock helper first took a stale pid file from the previous boot for its own lock (the pid was reused), so the LOCK wasn't held from the reboot at 04:14 to 04:18:45; only my own qube starts ran then, which need no lock. A NOTE line at 06:17:03 records that window (appended under a 20-second LOCK wait). `lock.sh` now ties the pid file to the boot_id. The run logs were never affected: their boot_ids are read on perf3bm.
- The END line at 04:31:50 first said my qubes were removed before `qvm-remove` had run (this version has no `-y`); after the removal I corrected that line in place while holding the LOCK for the edit.
- `e2e-u33f-blk` (lane EXP-U33-F01-FABLE, idle since its END line at 23:12) was running before my first reboot, which stopped it. I left it halted, as BRIEF asks for throwaway qubes outside their test, and said so in the END line.
- End state, checked: GRUB `saved_entry` unchanged, no `custom.cfg`, no `next_entry`; stock Xen command line; HWP request min 1, max 255, EPP 128, desired 0 and turbo on for all six cores; KSM 0; `xl list` shows only dom0; `rpm -V xen-hypervisor` shows only the mode flag of `/boot/efi/EFI/qubes/xen-4.19.6.efi`, which the vfat mount sets (fmask=0077), with no digest, size or mtime change. My qubes `e2e-exp-u57-a` and `e2e-exp-u57-b` are removed; `/root/e2e/EXP-U57` keeps the probes and logs, as other lanes' dirs do.
- Not used: perf2bm (EXP-U59 and EXP-U62 work there), aws3, aws4 and every nested lab. I skipped the nested Xen 4.22 topology boot because the source answers the question (`detect_extended_topology()` reads leaf 0xB only) and the observables such a boot gives (the `xen-cpuid -p` listing, Credit2 runqueues) can't show leaf 0x1F handling.
- aws2: the blobless xen.git clone and the publish staging dir in `/srv/lanes/EXP-U57/tmp/` are removed; what's left there is small notes and the harness's own dirs, under 1 MB.

## Model record

| Step | Model | Evidence |
|---|---|---|
| First measurements, lane EXP-11369-SIDECHAN (14 Dec) | Gemini 4 Neon (`gemini/gemini-4-neon`, xhigh) | orchestrator note (task st_01a272d5) |
| Number check and posting of comment 7690500383, judge JQ-11369 | Gemini 4 Neon after Claude Opus 5.5 declined intake | JQ-11369 SUMMARY.md |
| This lane: source reading, probes, bare-metal runs, decoding, analysis, proof README, comment text, tracker-fix text, lane notes | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, max) | `/srv/lanes/EXP-U57/out.jsonl`: 1,945 assistant messages at 06:59Z, all `claude-opus-5-5`; no refusal-fallback turn |
| Refusal-fallback chain of this lane | `anthropic/claude-opus-5-5:max`, `openai/gpt-6.3-astra:max`; Google excluded (`exclude_family`), Fable 5.2 down at lane start | `family.note` |
| Council (critics) | round 1 (plan): GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (the Fable 5.2 slot's actual model); text rounds: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the tool's replacement for the Fable slot, which gave empty answers in every text round) | `COUNCIL/EXP-U57-comment-7690500383-edit/round-*/SUMMARY.md` |

Independence: the first measurements ran on Gemini (Google family). This lane's measurements and analysis ran only on Claude Opus 5.5 (Anthropic family), so the re-check is by the other family, as the brief intends. Gemini models took part only as council critics of the text.

## Style checks

- Proof README (`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`): 0 failures, 0 warnings. The only INFO notes left are four W7 notes on an "It" whose antecedent is the subject of the sentence before, which W7 allows.
- Comment text (`--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues`): 0 failures, 0 warnings. The only INFO note left is W7 on "It saw activity", whose antecedent is the subject of the sentence before (which W7 allows; GPT 6.3 Astra said so in rounds 5 to 10).
- Tracker fix: the sentences I add pass with 0 failures and 0 warnings. The patched first-record page has 0 failures (the fix also removes its two lab qube names and "three-arm") and 40 warnings, all in the first record's own text by Gemini 4 Neon, which this fix doesn't otherwise change; that page needs the Fable rewrite the DOCS-REFRESH lane does.
- No branch or commit, so `--kind shape` and `--kind commit-msg` don't apply.

## Files (lab host `R/EXP-U57/`)

- `SUMMARY.md`, `STATUS`, `NOTES.md` (skills-loaded line, interim results), `findings.json` (verdicts V-01 to V-04, no new security finding), `covered-clean.md`, `source-review.md` (both Xen versions, line numbers), `issue-body-handoff.md`.
- `proof-for-publish/QubesOS__qubes-issues__11369-recheck/`: `README.md` (Claude Opus 5.5), `logs/` (536 run logs plus the FPU boot-log extract, lab names replaced by role names), `src/` (probes, decoder, scripts), `tables.md`, `results.json`.
- `tracker-fix/tracker-fix.diff` with the patched files under `tracker-fix/files/` and the base files under `tracker-fix/base/`.
- `correction/`: `PLAN.md`, `comment.md` (the text to post, with `PROOF_URL`), `CLAIMS.md`, `original-comment-7690500383.md`, `comment-r4.md` to `comment-r9.md` (earlier reviewed texts), `RESPONSES-round-1.md` to `RESPONSES-round-10.md`, `folds.json`, `tools/` (`fold_cmds.py` rebuilds the folds from the proof folder, byte-identical on 15 Dec at 06:56Z; `make_tracker_fix.py` builds the tracker fix).
- Queue item: `JUDGE-QUEUE/items/EXP-U57-comment-7690500383-edit.json`.
- `logs-raw/` (unscrubbed run logs), `probes/` (sources and scripts as run), `ref/` (the first record's README at 99b92ef5).
