skills loaded: qubes-code-quality qubes-description-quality clear-human-communication 2026-12-15T02:34Z
2026-12-15T02:51:47Z source review written (source-review.md); credit2 opt_runqueue default socket (credit2.c:457)

## 2026-12-15T03:31:05Z interim (Claude Opus 5.5)
- perf3bm stock boot 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d, KSM off (ksm/run=0), Xen 4.19.6-7, cmdline as in source-review.md, EAGER_FPU listed in xl dmesg.
- Lazy FPU arm 1 (stock, eager on): 0 reads with AVX in use out of 3.36e9 XGETBV(1) reads over 7 runs (covert 50/20/10/5 ms, covert 50 ms with busy idle, passive AVX2, passive SHA-512); XCR0=0x2e7 in the guest.
- HWP, always-busy receiver (freq_rx, no sleeps), pCPU 2 -> 8: no signal in stock, performance or stock-again (delta within +-0.5 MHz, decoder at chance). This differs from the posted +359 MHz stock result.
- HWP, duty-cycled receiver (100 blocks of 4000 adds, about 86 us, then sleep 0.9 or 4 ms): stock 64/64 x3 (receiver clock 4.61-4.64 GHz with the sender busy vs 1.13-1.28 GHz idle); performance preset 64/64, 64/64, 59/64 (gap 350-940 MHz); desired:35 29-32/64 (chance, gap -3 to 0 MHz); stock again 64/64, 64/64, 63/64. HWP request diff before/after restore clean.
- So the posted statement that 'xenpm set-cpufreq-cppc performance' closes the channel does not hold for a receiver that sleeps between short samples. The finder's receiver (hwp_rx.c, read after my stock and preset arms) sleeps 25 ms at both ends of each 200 ms slot and averages a 150 ms busy window, which hides the short wake-up effect.
- Plan: control run of the finder's pair (built from its source) in the same arms; then one-shot boots b1 spec-ctrl=eager-fpu=0, b2 cpufreq=hwp:verbose,hdc=no, b3 spec-ctrl=lock-harden, b4 stock. e2e-u33f-blk (EXP-U33-F01-FABLE, idle since its END at 23:12) will stop at the first reboot; recorded in SWAP.log.

## 2026-12-15T03:49:01Z b1 spec-ctrl=eager-fpu=0 (boot 874d3696-9835-4111-a2a2-15ed3cb0a91c, KSM off)
- xl dmesg: EAGER_FPU absent from both Support lines. Guest XCR0=0x2e7 (PKU on).
- Covert, sender sleeps in 0 slots: 50 ms 64/64, 20 ms 61/64, 10 ms 24/64, 5 ms 38/64 (decoder fails: the sender holds the core for a whole busy slot and the receiver gets no reads in it). Covert 50 ms with an integer-loop idle: 64/64. Passive AVX2 20/20, passive SHA-512 20/20 (tp10 tn10 fp0 fn0).
- The finder's covert sender (read after these runs) stays busy in both slot types, so Credit2 alternates the two vCPUs inside every slot; my 100/200 bit/s runs therefore don't test the posted 61/64 at 200 bit/s. Plan: second eager-fpu=0 boot with xin_fast.sh (integer-loop idle at 20/10/5 ms).
- Overhead vs stock s0 (min of 7 runs, stock HWP / performance preset): yield 1T 2493.4/2488.5 vs 2514.9/2511.1 ns; yield 4T 624.0/625.5 vs 618.6/615.0 ns; qrexec true median 163.9/137.6 vs 159.4/140.6 ms; 1 GiB qrexec median 1207.8/1229.9 vs 1165.8/1193.0 MB/s; qube start median 7859/6524 vs 7089/6707 ms. AVX share test (two qubes, one core, 10 s): 41.65-41.66M vs 41.65-42.23M blocks per trial. No consistent direction: within run-to-run spread.

## 2026-12-15T04:00:27Z b2 cpufreq=hwp:verbose,hdc=no (boot d3c6fe00-50cf-403b-9d6d-c32d3dd54cfd, KSM off)
- The HDC line is logged at debug level (hwp_verbose, hwp.c:75-79), so it isn't in this boot's xl dmesg without loglvl=all. The option parsed: hwp_cmdline_parse (hwp.c:126-145) warns 'option not recognized' at warning level on a bad option and no such line is in xl dmesg; the finder's boot on this host with the same option string plus loglvl=all printed 'HDC supported, disabled'.
- Duty-cycled receiver: stock EPP 64/64 x3 (gap 3420-3494 MHz); performance 64/64 x3 (gap 613-1126 MHz); desired:35 26/64, 42/64, 28/64 (gap -2.4 to +1.2 MHz); stock again 64/64, 64/64, 63/64; turbo off (EPP 128) 64/64, 62/64, 64/64 (3.44 GHz busy vs 1.16-1.31 GHz idle). HWP request read back identical after restore.
- Finder's receiver: stock 64/64 (+359.4 MHz), performance 34/64 (+0.5), desired:35 29/64 (-6.4), stock again 59/64 (+308.9).

## 2026-12-15T05:16:47Z b3 to b5, cleanup, write-up (Claude Opus 5.5)
- b3 spec-ctrl=lock-harden (boot 26c1e968-e3bf-45f7-9703-1489a1144768): LOCK_HARDEN in Xen settings. sched_yield 1T min 2515.9 ns (stock HWP), 2510.3 (performance); 4T 627.5 / 631.4.
- b4 spec-ctrl=eager-fpu=0 (boot 4e216aac-a548-4b51-9dc3-d2a27c063fc5): covert 50 ms 64/64 (sleep and int idle), 20 ms 60/64 sleep, 64/64 int; 10 ms 55 sleep, 64 int; 5 ms 18 sleep, 60 and 62 int; passive 20/20 x2.
- b5 stock again (boot 7824a2b8-eb42-41a8-83e8-a7c58072aefd): lazy-FPU sets: 0 of 4,596,910,585 reads with AVX in use (11 runs). sched_yield 1T min 2485.1 (stock HWP) / 2475.4 (performance); 4T 627.7 / 613.9. Duty arms: stock 64,64,64 and again 64,63,64; performance 64,64,64; desired:35 29,25,33. xl dmesg: 'Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU'.
- Lock hardening verdict: one-thread min with lock-harden is 1.0 and 30.8 ns above the two stock boots, which differ by 29.8 ns; four threads under the performance preset 2.7 to 2.9% slower than both stock boots. Posted +1.2% (1T) is the size of the boot-to-boot variation.
- SWAP.log slips fixed: boot_id in START lines (aws2's, NOTE line 04:19:32); stale lock pid on b5 (lock not held 04:14-04:18:45, only own qube starts); END line said qubes removed before removal (corrected in place under the LOCK).
- Cleanup 04:31-04:34: qubes e2e-exp-u57-a/b removed, GRUB/HWP/turbo/KSM stock, rpm -V only vfat mode flag on xen-4.19.6.efi; LOCK released; e2e-u33f-blk left halted.
- Write-up: proof-for-publish/QubesOS__qubes-issues__11369-recheck (README by Claude Opus 5.5, style-check --kind issue 0/0); tracker-fix.diff (applies to tracker 7af8092; page 0 failures, 40 warnings in the first record's own text); correction comment through council rounds 1 (plan), 2 and 3 (text).
- The lane's JS kernel restarted once at about 04:16 (helpers redefined); the conversation context was intact, so the skills stayed loaded (no compaction).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T05:41:03Z (after a context compaction)

## 2026-12-15T06:55:16Z late findings and council (Claude Opus 5.5)
- Revised lock-hardening verdict (supersedes the 04:3x line above): the two stock boots weren't alike. s0 had dom0_uptime 78682 s with an idle qube of another test running (other-qube in its xl list); b1 to b5 were fresh (89 to 305 s) with only the two test qubes. One thread, default HWP: b3 2515.9 against b5 2485.1 (+30.8 ns, 1.2%, the first record's figure) and s0 2514.9. So the runs can't separate a cost of that size from differences between boots; four threads under the performance preset 2.7 to 2.9% slower than both. Comment, README, tracker fix, findings.json and SUMMARY say this now.
- SWAP.log NOTE appended at 06:17:03Z (under a 20 s LOCK wait) for the 04:14:13 to 04:18:45 window without the LOCK.
- Proof folder: lane ID removed from the src/decode.py docstring (only line 2 differs from the as-run copy); other-lane-qube renamed other-qube in 38 logs; leak grep clean; README style-check 0/0.
- Council EXP-U57-comment-7690500383-edit: round 1 plan, rounds 2 to 10 text; rounds 4 to 9 clean; points that could be read as wrong fixed and re-checked each time.
- TIGHTEN-POSTS-20261214-r01 (same comment) has held/<id>.md; its items/ JSON points at TIGHTEN-COMMENTS r01, whose text keeps the refuted performance-preset claim: must stay held.
- skills loaded again after the compaction: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (line above).
