# Council responses

## Plan, round 1

| Review point | Resolution |
|---|---|
| Missing AI trailer in plan | Accepted. Require the parenthesised disclosure after the proof link. |
| Ranges and earlier samples | Accepted. Show warm sample sizes and ranges, the earlier stock set, and the first client-only trial. The earlier stock result was a separate set, not a single sample. Label the cold results with their counts and leave the instrumentation caveat in the proof. |
| Evidence tier and KSM | Accepted. State nested Qubes, no bare-metal comparison, KSM off, and the actual RPC counts. |
| Tested versions and reference names | Accepted. Name the tested updater and `gbulb` versions and qualify PR references. The proof links the specific PRs in the server stack and the migration commit. |
| Internal CLI flag and arm label | Accepted. Use plain language in the reply and give the flag and arm labels in the proof. |
| Decisive trace fold | Accepted. Fold the startup error and the decisive second-click trace fields; keep full records in the proof. |
| Conflicting answer order | Accepted. Answer both questions before the timing comparison. |
| Exact busy state and second action | Accepted. State that Next stays enabled, there is no spinner, and the restart phase is reached before the confirmation renders. The test intercepted restarts. |
| Four rows | Retained. The requested comparison has four different working-listener configurations. The slow provisioning set and the broken listener do not add table rows. |
| PyGObject and migration commit | Accepted. Explain in the proof why those are source context, not a tested replacement for the listener workaround. |
| Screenshot placement | Keep the images on the proof page. A still cannot show when the second click was dispatched; the compact fold gives the timestamps and the proof shows comparisons side by side in reading order. |
| Plan sentence style | Accepted. Split the dense sentences and remove the possessive on the experiment label. |

No code diff: this is prose only.

## Reply, round 2

| Review point | Resolution |
|---|---|
| Startup sentence crowded with code names | Accepted. State that the listener starts too early and fails, and leave the exact call order on the proof page. |
| `CurrentState` gloss | Accepted. Keep the measured count and cut the explanation of the method name. |
| Cold timings | Moved to the fold with the missing paired-trials caveat. Ben can read the warm comparison without it. |
| Startup medians | Moved to the fold. The user asked that the reply carry these medians. |
| X11 input details | Put the three reproduced inputs in the lead and their measured timing in the fold. |
| Repeated listener error in fold | The exact error now appears only in the trace fold. |
| Links and PR stack | The proof page names and links each server PR. `PROOF_URL` is filled by the judge only, and the pre-substitution bytes are hashed. |
| Applicability and trial selection | The proof names the tested versions, includes the first client-only sample and all three stock post-provisioning samples, explains how the listener was started, and says the restart was intercepted. |
| 14 candidates vs 15 running qubes | The proof defines the candidate classes and explains that the walk checks ancestry, not just the immediate template. It is a diagnostic, not a proposed fix or a drop-in benchmark. |
| Skimmed disclosure | Keep the exact wording from the brief. |

## Proof README, round 1

| Review point | Resolution |
|---|---|
| Redundant runner caveat | Keep one short sentence saying which separate inputs the runner needs. Do not claim the folder reproduces the stack without those inputs. |
| Overloaded listener sentence | Split the tested packages, scheduling, GTK dispatch and failure into separate sentences. |
| Repeated stock range and count | Keep the 22.6 ms median and diagnostic link in the explanation. The scaling table gives the range and sample size. |
| Too many RPC-path names in one sentence | Split the derived-qube walk from the power-state check. |
| One-template repetition | Kept at the timing-table boundary so its population is clear. |
| Earlier stock set note | Keep the reason for the separate baseline and distinguish it from the warm steady-state comparison. |
| Mid-stall caption repeats itself | Combine button state and the absence of an indicator in one caption with the trace. |
| Which reply and which server revisions? | Link Ben's original comment. Link the tested PR numbers. The archived evidence identifies the stacks but does not pin every tested PR head; the proof does not claim a turnkey rerun. |
| GTK heartbeat and X11 interception | Give the observed mouse-run heartbeat gap and name the stack. Say the hook, not a completed restart, hid the window. |
| Earlier warm, cold, and 50-qube samples | Keep sample counts and the outlying client run. The cold note already says the samples include tracing and are not paired. Do not infer a causal speed-up from that cold comparison. |
| Diagnostic equivalence | Say that the walk followed template ancestry, name the candidate classes, and compare with the 12 restart candidates. Do not project that sample to other configurations. |
| Relative links and PNGs | The publisher's evidence check returned an empty missing-file list. All three unedited full-screen PNGs match the original digests and have the LFS attribute. |
| Skimmed supporting detail | Keep the KSM record because these are timing claims. Keep enough methodology, raw evidence links and caption text to distinguish each full-screen capture from what its trace proves. |

## Proof README, round 2

| Review point | Resolution |
|---|---|
| Cut the sentence about the slower stock set following qube-pool creation | Retained as a scope fact. It gives the reason not to treat the two stock medians as interchangeable. The reader correctly distinguished them. |
| Check link target and migration commit | The public issue comments read returned that ID under Ben's login. The upstream commit metadata confirms `5bcf944` is the updater asyncio migration. The proof does not claim it fixed the tested failure. |
| Check artifacts, redaction, images and numerical claims | The publisher's link and authorship gates passed. Every proof path passed the ignore check. The three images were inspected, matched by hash, and checked for LFS. The staged JSON gives the reported medians and counts. |
| Check Back placement and what the interception changes | The single-click capture shows Back at the former Next location. The mouse trace gives two invocations, no cancel call, and a restart entry. The test hook only enters after the second handler, records this call and hides the window. The proof does not claim it exercised the body of the real restart method. |
| Pin the exact PR snapshots | The supplied evidence does not pin every tested PR head. The five server PRs are a measured stack, not five individual results. Do not present the linked runner as self-contained. |
| Explain counts and sample selection | The profile JSON shows one List and 28 feature queries in addition to the two major RPC classes. The proof reports single-run and two-warm-run results with their counts, and separately reports the first client-only sample. The candidate count excludes dom0; the diagnostic then filters by ancestry and disposable type. |
| Human inspection and separate listener issue | No human check is claimed. No separate issue or regression claim is needed for this reply. |
| Skimmed records, captions and model key | Keep them in the proof rather than widen the reply. They identify the evidence, show what the images do and don't prove, and name the actual routes. |

## Reply, round 3

| Review point | Resolution |
|---|---|
| Cut the timestamp units | Retain them: this is the only label for the units of the quoted trace fields, and the reader correctly restated the effect. |
| Placeholder and unnamed server PRs | The publisher will replace the single placeholder with the reviewed proof README permalink. The proof page links the five PRs individually. |
| Residual delay and possible updater changes | Keep the residual delay and GTK calls. Do not propose or claim verification of a further fix in this reply. |
| Listener workaround and intercepted restart | The proof explains the active-loop workaround and links the instrumentation. Retain the concise interception sentence so the visible lead doesn't imply an actual restart. |
| Slower samples outside the measured warm comparison | Keep both in the visible reply as requested in the plan review. The stock observation is just after provisioning, not the cold comparison in the fold. We do not have a reason to claim the first client-only run was deliberately cold. |
| Running-only comparison | The proof explains the list, candidate filter, ancestry walk, and 12 matching restart candidates. It is a single separate diagnostic, not a claim to collect all updater properties. |
| Skimmed disclosure | Keep the exact required line. |

Both final reviews are clean. The staged reply and proof match the Sol-authored council inputs, not the cut copies. No further edits were applied to either public text.
