# PLAN: XEN-QI-32-edit, issue-edit of QubesOS/qubes-issues#11369 [feat:low]

Problem. #11369 is our open feature request asking Qubes OS to change four Xen defaults, and its FPU item still says "No AMD hardware was available". A bare-metal AMD Zen 5 run has since shown the lazy-FPU activity leak with stock R4.3 defaults and no measurable cost for eager switching, so the body must carry that current state for severity tracking.

What the reader must learn first. On AMD systems with R4.3 defaults, any unprivileged program in a qube can tell when another qube that just ran on the same CPU core used AVX instructions, but never what the registers held. This was shown on a bare-metal AMD Ryzen 7 9700X. R4.4 (Xen 4.22) always switches eagerly, and R4.3 needs one option on the built-in Xen command line.

Facts that carry the severity (all from FACTS.md):
- attacker: an unprivileged program in any qube; boundary: the activity of another qube that ran before it on the same core; it learns whether AVX registers were in use, never their contents;
- precondition: lazy FPU switching, the R4.3 default on all AMD CPUs (also Intel outside family 6 and some Atom and Knights models);
- shown on AMD Zen 5 with stock settings: 64 of 64 bits at 20 bit/s between a sender and a receiver qube on one core; AVX2 and OpenSSL SHA-512 bursts told from idle in 20 of 20 windows; PVH and HVM qubes; with `spec-ctrl=eager-fpu=1` none of 11,152,328,511 reads in 24 runs over 2 boots showed AVX state in use;
- limits: activity only, no data; eager switching cost nothing measurable on either host; workaround is one Xen option.

Options.
- A. Smallest in-place edit: keep the SMT frame paragraph first and put the grounds in the lead of item 1. Closest to the text maintainers already read, but the first paragraph still doesn't say what goes wrong or for whom.
- B. Open the problem section with two or three sentences that give the lazy-FPU grounds and the AMD result, then keep the frame and the four items; item 1 keeps its mechanism sentence and adds the AMD run, the fix status and the workaround. Puts the one demonstrated effect first.
- C. A comment instead of an edit: the priority judge already decided `update` (FACTS.md, "Decision and post").

Choice: B. Evidence: qubes-description-quality T1 (the point first) and D4.3 (severity carried by the effect and its limits); the queue rule that security items carry the four grounds in their first paragraph; the maintainers' own `security` label on #11369. The kind stays `feat:low`, as the judge set it, because the issue as a whole asks for four default changes.

Unchanged word for word: the four Feature request headings, items 2 to 4, the hybrid Intel bullet, the "I don't propose" paragraph, the value section, the checklist heading with its line, and the Intel re-check fold.

What the text leaves out: how the probe reads the state (no exploit steps), the 47.4% figure from raw PV and PVH test domains (they weren't qubes), function names such as `should_use_eager_fpu()`, a new AMD trace fold (the fact sheet has no verbatim lines, so the proof page carries them), the "not reported separately" note, and any edit of our 16 Dec comment (no queue kind edits a comment in place, and FACTS.md item 6 says to leave it then).

Writer input. FACTS.md, unchanged, is passed as `--facts`, and CURRENT-BODY.md, the issue's current body from GITHUB-SNAPSHOT (taken 2026-12-21T08:44:38Z, issue updated 2026-12-17T20:13:03Z), as `--diff`. A complete-body edit can't keep items 2 to 4 "as they are" without their text. This is the one deviation from "read only your fact sheet", and it covers only the issue being edited.

Task line for prose_writer.py:
Write the complete new body of our open feature request #11369: the file labelled diff is its current body. Keep its four Feature request headings, items 2 to 4, the hybrid Intel bullet, the "I don't propose" paragraph, the value section, the checklist heading with its line and the re-check fold word for word. Open the problem section with two or three sentences giving the lazy-FPU grounds from the fact sheet (an unprivileged program in any qube, the previous qube on the same core, activity but never contents, the R4.3 default on all AMD hosts, shown on a bare-metal Ryzen 7 9700X). Then change only item 1, the eager-FPU bullet of the solution section, the fix status and the proof links (all at tracker commit 583df300), as the fact sheet's "What the edited body must say" lists. End with one disclosure sentence saying that AI models ran the measurements, Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it, and nothing was checked by hand.
