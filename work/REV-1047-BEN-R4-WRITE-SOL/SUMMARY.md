# REV-1047-BEN-R4-WRITE-SOL

This lane prepared one top-level maintainer-priority comment for
QubesOS/qubes-core-admin#1047. It answers Ben Grande's December 19
questions and December 21 follow-up. The queue item is
`REV-1047-BEN-R4-reply`. There is no PR edit, branch change, code patch
or push. The reply asks whether to keep
`Fixes QubesOS/qubes-issues#9902` and leaves the line as it stands.

## Evidence

The reply uses the December 21 measurements from
`REV-1047-BEN-R4-BENCH-20261221`. `NOTES.md` records what was verified,
including the independently pooled warm listing medians, listing
output parity, the earlier probe maxima, the KSM state and the
limits of the December 19 timeline reconstruction.

`proof-for-publish/QubesOS__qubes-core-admin__1047-r4-pvh-concurrent/`
contains the proof README and 92 source artifacts. Both the
concurrency summary and profile breakdown replay exactly from the
scrubbed samples. The source directory did not contain the standalone
runner logs or `SWAP.log` named in its inventory. The supplied
profile traces, RPM provenance, stock-restore record and KSM
records are included. No new live run was made by this writer lane.
Neither `qvm-usb attach` nor GUI responsiveness was tested.

## Models used

| Step | Model |
|---|---|
| R3 reconstruction, code inspection, RPM builds, benchmark scripts, live R4 measurements, profiles and facts collection | `ai-gateway/gemini/gemini-4-neon` |
| Raw evidence cross-checks, redaction, plan, reply and proof README | `openai/gpt-6.2-sol` |
| Council plan and prose review | `ai-gateway/gemini/gemini-4-neon` |

The R4 and writer attributions come from the actual assistant
message records. The plan, responses, and reviewed copies are in
`COUNCIL/REV-1047-BEN-R4-WRITE-SOL-council/`. The final style reports
are in `style-check.txt`.

## Final checks

The authorized round-four council ran as `--kind reply` and returned
`RESULT: clean (0 open reader points)`. The queued body is the reviewed
Sol input. `round-4/RESPONSES.md` records why the cut-only copy was
not used, including the need to keep what #1047 changes. The unchanged
README passed the reader check in round three. Both final style
checks had zero failures and zero warnings.

The raw traces replay, and all 93 proof files on the lab host match the
local staging copy. The publisher's authorship check returned `OK`.
No proof path matched the tracker ignore rules. The judge will fill
`PROOF_URL` with the proof README's commit permalink; this lane did not
publish the proof or post the comment.
