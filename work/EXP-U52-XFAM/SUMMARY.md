# EXP-U52-XFAM: cross-family review of EXP-U52

Two findings hold up as security issues, both in Chris Su's Qubes Air projects. The other EXP-U52 findings are bugs, refuted claims or duplicates. VERDICTS.md has one row per finding, with the reason and the evidence.

slchris/qubes-salt-config `grpc-policy.sls` (sec:mid) and slchris/qubes-air `30-qubes-air.policy` (sec:low) each keep a rule that lets an allowed local qube call the relay's transport service directly. In Qubes OS 4.3, dom0 never checks policy for the rewritten transport call. So these rules do nothing for legitimate calls, and they let a compromised qube skip the dom0 prompt and the per-target grants for RemoteVMs. The qubes-salt-config case is proven end to end with the shipped v0.2.3 binaries. The qubes-air case is proven only up to the relay's SSH transport.

The verifier's two queue items can go ahead after the corrections listed in VERDICTS.md. One issue on slchris/qubes-air that names both files would be quieter than two. Findings 02 to 05 stay tracker-only at bug:low, as both earlier lanes said.

## Which model did what

| Part | Model, counted from the transcripts on aws2 (evidence/model-mix.txt) |
|---|---|
| EXP-U52: audit, live runs, reports, patches | Google Gemini 4 Neon through the refusal fallback (480 of 480 assistant messages) |
| EXP-U52-ver: intake reads and clones, 12:21-12:33 UTC | Anthropic Claude Fable 5.2 (140 messages) |
| EXP-U52-ver: analysis, bare-metal run with the real binaries, verdicts, queue items, 12:35-12:59 UTC | Google Gemini 4 Neon through the refusal fallback (185 messages) |
| EXP-U52-XFAM, this lane: reading, checks, verdicts, VERDICTS.md and SUMMARY.md | Anthropic Claude Opus 5.5 (46 of 46 assistant messages when counted before writing this file; no refusal, no fallback) |

The verdicts in VERDICTS.md therefore come from a second model family. This lane wrote no patch and no public text. None of the earlier patches is fit to send (VERDICTS.md, "Where they go, and fix status").

## What ran where

Reading, the shallow clones (about 15 MB, deleted afterwards) and the qubes-salt-config test runs used aws2 under /srv/lanes/EXP-U52-XFAM. On the lab host aws I only read the lane dirs, the judge queue, the tracker and the qrexec clone.

perf3bm was used read-only: journalctl, the repo files, and a check for leftovers that found no u52 qubes or policies. No qube was started, no package was swapped and no lock was taken. No nested lab was booted, so no capacity check was needed. Nothing was posted, pushed, commented or mailed, and no subagent was started.
