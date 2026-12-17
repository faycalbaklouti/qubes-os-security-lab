# OPEN: round-5 gaps that still lack a finished review, a cross-family verifier or a submission decision

For the orchestrator, 17 Dec 2026 14:45 UTC. R = `/srv/qubes-lab/runs/completion-20261212`. Evidence for each line is in `R/COVERAGE-GAPS-20261217/GAPS-STATUS-20261217.md`.

## No finished review

1. **EXP-U69 (rank 3, row 10, Linux Xen back ends).** The source pass is done (Gemini 4 Neon, 37 finished messages, eight leads, none run). The lane was resumed on Claude Opus 5.5 at 14:27Z for the dynamic part and is running (`run_lane2.sh EXP-U69 anthropic/claude-opus-5-5`, transcript written at 14:43Z, no STATUS). The two `sec:mid` candidates EXP-U69-01 (netback zerocopy completion after `vfree`) and EXP-U69-02 (pciback op against detach) are unverified. perf3bm still runs Xen 4.19.6-7, and perf2bm runs 4.19.6-9.
2. **Row 33 (EXP-U36, `main` features).** EXP-U36-LIVE-RUN covered only 4.3.2. Environment B (R4.4) never ran because aws4 was unreachable, so 01, 02 and 06 have no verdict where they apply, and 05 has none because GPT 6.3 Astra declined. Its proof folder `EXP-U36-LIVE-RUN/proof-for-publish/QubesOS__EXP-U36-live-verdict` is not published.

## No cross-family verifier

3. **EXP-U69-ver** hasn't started, and its `lane.conf` names `anthropic/claude-opus-5-5`. The finder's live part now runs on Claude, so a Claude verifier wouldn't be independent for that part. Either run the verifier on Gemini or GPT for the leads the Claude resume touches, or split it: Claude for the Gemini source leads, another family for the Claude live results. Count the resumed finder's transcript before choosing.
4. **EXP-U70-ver-NEW-01** (gntdev shift overflow, `bug:low`, tracker only) was found by the Gemini verifier, and no other family has checked it. It is low and tracker-only, so this is for the record only.
5. **EXP-U72-ver-N1** (Xen major-upgrade check reads UpdateVM-chosen file names, `bug:low`) is the same case: found by the Gemini verifier, tracker only.

## No submission decision yet (confirmed security findings)

6. **EXP-U67-01** (Xen `GNTTABOP_cache_flush` overrun, Xen `sec:mid`): item `EXP-U67-ver-xen-gnttab-cache-flush-overrun`, held at 05:00Z by proof_step.py. Its README names 13 wildcard patterns (`logs/A2-*` and so on), and the check reads them as literal paths. EXP-U67-ver's resume found every log pair present (STATUS `blocked`). Decide: fix the check or have a Claude writer list the files by name, then publish, run the council and send to security@xenproject.org alone.
7. **EXP-U70-F01** (privcmd ioreq alias in unreleased `qubes-dev`, `sec:low` or `bug:low`): item `EXP-U70-ver-privcmd-pv-ioreq-alias`, held at 04:42Z. Three things are needed: the routing decision for unreleased R4.4 code (a qubes-issues issue now, a note to the developer, or the tracker until a preview ships, as with EXP-U35 F01); a Claude writer lane not named `*-ver` to write the verifier README and fold in the `i_mmap` corruption; and the council.
8. **EXP-U71-F02** (FRED PV IBPB skip, Xen `sec:low`): judge JQ-MAIL-XEN-U71-20261217 held it at 14:32Z because the council record isn't clean. A Claude writer must answer both rounds in RESPONSES.md, add the reviewer to the disclosure line and rerun the council.
9. **EXP-U71-N01** (`bug:mid`, Qubes patch 1016 breaks the cpufreq fallback on Intel without HWP and on AMD). It is non-security and tracker-only under the 14 Dec stop, but the verifier found it explains the open user report qubes-issues#10350, and marmarek's steer puts user-reported issues first. This needs the user's decision on whether it goes out.

## Record corrections (no submission)

10. LHF-SWEEP-SH-RUST-20261217-ver's SUMMARY said GPT 6.3 Astra did every verdict; that model line (line 31) was corrected on 17 Dec. Its main verification transcript (`out.jsonl`) shows 96 completed assistant tool-use responses, all from Claude (Opus 5.5 66, Fable 5.1 30), and 10 GPT 6.3 Astra records, all errored, with no completed GPT response. Reflection transcripts are not verification and aren't counted.
11. The six separate done mail records in the private receipts, each with a Message-ID field and a reported send time between 14:19Z and 14:41Z on 17 Dec, are not in the tracker's `ops/completion-2026-12-12/ACTIONS.md`: not in its 13:46Z sync, and not at public tracker snapshot `ac832cf`. Six records are not six unique findings, not evidence of delivery or of upstream action, and not permission to send or expose private mail. Check the next sync.
12. The kernel check of section 5 of PLAN.md (do `qubes-linux-kernel` 6.6.165 and 6.1.195 carry XSA-544 to 547?) has a record in `CHECK-KERNEL-XSA-544-547-20261217` logs 03 and 04: five matching upstream backport records for each of 6.1.195, 6.6.165, 6.12.122, 6.18.68 and 7.3.9. Of these, only 6.12.122-1, 6.18.68-1 and 7.3.9-1 were in the R4.3 current-testing index snapshot. This is source and package-index evidence only, not a build, installed-system, runtime or boot check.
