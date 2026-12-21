# POSTJUDGE-20261221-0847-1

| Item | Decision | Reason | Style check |
|---|---|---|---|
| XEN-QI-4-issue (new issue on QubesOS/qubes-issues, `Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]`) | hold | The body claims a live crash on upstream Xen but has no fold with the observed trace (D3.7, AGENTS.md 6a), and the linked trace 48 lists no model per step. Lane XEN-QI-W-4 adds one fold of decisive trace 48 lines and a Claude-written proof README with the per-step model list, then runs a council round the orchestrator grants. All other checks pass. | `--kind issue --sec` on the exact bytes (sha256 5d3a6130...): 0 failures, 2 warnings. S6 on line 31 is a false join at the abbreviation "21 Dec.". W12 is two possessives in a plain factual sentence. |

Verdict: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/XEN-QI-4-issue.json` (written to a temp file, then renamed). No mail items were in this batch.

## What was checked

- **Proof:** trace 48 and the reference patch at tracker commit 583df300 back every observed claim in the body. The four xen.git heads match xenbits. The bind and deassert code at staging and stable-4.19 matches the body. The qubes-vmm-xen versions match (release4.3 60777e8 = 4.19.6-9, main 9b0525d = 4.22.0-1). xen-devel msg00879 is our RFC of 11 Dec. AGENTS.md 5.1 at staging says what the body says.
- **Duplicates:** none found in submissions.md, the queue dirs, the snapshot or two live anonymous searches.
- **Second family:** the finder's model isn't recorded. Claude reviews (16-opus, Fable 5.2, the priority judge) and the Gemini planning lane XEN-QI-PLAN-20261221 both confirmed the bug.
- **Council:** rounds 1 to 3 are clean, and the body is round 3's cut text byte for byte.

## Steps and models (from the transcripts)

| Step | Model |
|---|---|
| This judgement (all checks, verdict, summary) | anthropic/claude-opus-5-5 (this lane's transcript; the first attempt of this turn was declined by claude-opus-5-5 and re-ran on claude-opus-5-5) |
| Issue text (writer lane XEN-QI-W-4) | anthropic/claude-opus-5-5, 129/129 assistant messages; prose_writer MODEL.txt claude-opus-5-5 |
| Council rounds 1 to 3, cut critic and reader | openai/gpt-6.3-astra |
| Facts, priority and title (XEN-QI-PRIO-20261221) | anthropic/claude-opus-5-5, 285/285 |
| Planning and provisional tag (XEN-QI-PLAN-20261221) | ai-gateway/gemini/gemini-4-neon and gemini-4-carbon, 144/144 |
| Finding, trace 48 run, reference patch | not named in the records (advisory 37); source reviews by claude-opus-5-5 and claude-fable-5-2 |

lanes4 doesn't resolve from aws2 (`Could not resolve hostname lanes4`). No lane of this item ran there: every transcript the item needs was read on aws2.
