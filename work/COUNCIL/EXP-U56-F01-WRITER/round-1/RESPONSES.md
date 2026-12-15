# RESPONSES, council EXP-U56-F01-WRITER round 1 (plan)

Author: Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`; passed as `anthropic/claude-opus-5-5` so the pool's Opus is not its own critic). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s and counts as not done.

Outcomes: fixed (in the plan and the texts written from it), rejected (with reason and evidence), or out of scope.

## GPT 6.3 Astra

| # | Point | Outcome |
|---|---|---|
| B1 | Report privately to security@ first, hold everything public | Rejected. The owner decided this (standing rule of 14 Dec: "No embargo for our findings: treat them as public from the start; send Xen findings to xen-devel or tell the security list they are public, and never promise private-first reporting"; restated as the "POLICY RESOLUTION" of this lane's brief). The plan records the conflict with rule 1 of Xen's AGENTS.md; the mail says once, plainly, that the research is public and goes to the list and the security team together, and argues nothing. |
| B2 | Stefano's reply cited as support for public disclosure, no archive link | Fixed. Cited for the report format only, with the archive: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html ("Bug reports without a patch, ideally with a short description and a reproducer"). The public status is attributed to our own policy. |
| B3 | Deployment claims beyond the evidence | Fixed in part. The opening of both texts states that the runs were on an emulated FRED CPU, not silicon. The Qubes paragraph now gives configuration facts (dom0 and stub domains run in PV mode in R4.4) and marks the consequence as untested on Qubes with FRED hardware. Not dropped: the brief requires the R4.4 scope and "R4.3 unaffected" in the opening lines. |
| B4 | "Never memory" and "status bits" unsupported | Fixed. Observed: page-fault addresses only. By code reading (`entry_from_pv()` passes `fi->edata` of the slot to `handle_PF()`) and the FRED event-data definition: the value can also be `#DB` or NMI status bits or `XFD_ERR`, marked as code reading. The limit is stated as what the code passes: one event-data value per fault. |
| B5 | Reconstructed files mixed with originals; hashes | Fixed. README marks the two files recovered from the verification run record (dom0 init, guest config: last written 10:17Z, unchanged when the image of the `dom0v2-*` runs was rebuilt at 10:54Z) and the published-steps rerun of the dom0 test checks them. Hash files cover images, not logs; images are not published and not modified; per-run `meta.txt` holds the hashes each run booted; `verification/build/SHA256SUMS` predates the 10:54Z rebuild for the dom0 image and the probe, which the README says. Duplicate `runs.sha256` removed. "Keep the evidence private": rejected as in B1. |
| N1 | Subject (b), no tag | No tag: accepted. Wording: tightened (a), `x86/fred: #PF on ERETU gives PV guests fault addresses of other domains` (69 characters), because the security team needs the effect in the subject; the scope is in the body. |
| N2 | Opening sentence | Fixed: effect first in a main clause, no identifiers; mechanism later. |
| N3 | Shape 3(a), self-contained | Accepted, minus "remove the public-link sentence" (rejected, B1). |
| N4 | No patch, no corrected line | Accepted. |
| N5 | One compact comparison; tested vs inspected revision | Fixed: one 3-row table; `staging` tested at 3ddf525d3708, read at 217b999d4264 (same `handle_eretu_event()`, sha256 of the function body equal). |
| N6 | "Shipped R4.4 hypervisor" | Fixed: "xen-hypervisor-4.22.0-1.18 from the Qubes OS R4.4 development repository". |
| N7 | Ticket 7(a) | Accepted. |
| N8 | Provisional `[sec:mid]` | Rejected. D4.4's skeptical bar: addresses and status bits only, FRED hardware with FRED in use (AMD Zen 6 by default, Intel opt-in tech preview), PV attacker and victim on one CPU, timing, emulated only; no released Qubes OS version affected (R4.4 unreleased, R4.3 has no such code). `[sec:low]` for our queue item; Xen's security team sets its own severity. Gemini 4 Neon chose `low` too. |
| N9 | Drop refusal history; name only completed reviewers | Fixed: "log recheck by Gemini 4 Neon"; the reviewers in the line come from the "actual" column of the final rounds' SUMMARY.md. |

## Gemini 4 Neon

| # | Point | Outcome |
|---|---|---|
| B1 | 4.21 status, architecture, Intel model in Bochs | Fixed. Checked: 286059a3bbc7 is not in `stable-4.21`; 4.21's docs say "Default: `false`" and "Support in Xen is a work in progress and disabled by default". x86-64 only, and FRED turns PV32 off (`traps-setup.c`, "Disabling PV32 due to FRED"). All runs used Bochs's Intel `wildcat_lake` model with `fred=1`; neither AMD's default-on path nor any silicon was tested. The texts say the result relies on hardware delivering the ERETU `#PF` address as event data, as the FRED specification and Bochs do. |
| B2 | Entry-to-fault path, named commits, package, regression names, status bits | Fixed. Path with lines at RELEASE-4.22.0 (`d45d5687f144`): ERETU `entry-fred.S:53` faults, `entry_FRED_R0` calls `entry_from_xen()` (`entry-fred.S:69`), `handle_eretu_event()` (`traps.c:2637`) sets the recovery to `entry_FRED_R3` (`traps.c:2552`), which calls `entry_from_pv()` (`entry-fred.S:17`), which passes the slot to `handle_PF()` (`traps.c:2358`), which injects it as `%cr2` (`traps.c:1804`); the context switch copies `CTXT_SWITCH_STACK_BYTES` only (`domain.c:2111, 2127`). Arms named (RELEASE-4.22.0, `staging` 3ddf525d3708, package `xen-hypervisor-4.22.0-1.18`); regressions named (example, selftest, pv-iopl both variants, xsa-296). Status bits: code reading, as in Astra B4. |
| B3 | Provenance, hashes, inline patch, boot_id, Gemini code | Provenance and hashes: fixed as in Astra B5, plus a published-steps rerun of the dom0 test. Inline patch: every published file was scanned for diff headers and the corrected line; none; the verifier's build script, which edits the line inline, is not published. boot_id: rejected; boot IDs identify our lab hosts' boots, readers need nothing from them, and the first set's copies already removed them. Gemini-written harness code (probe, dom0 program, init, run scripts): kept unchanged as test code, which AGENTS.md lets Gemini write ("harnesses, test scripts"); no Gemini-written prose is published; the README is Opus-written and labels these files as the second set's. |
| B4 | Grounds in Xen's model; stub-domain exception; Stefano; XSA-549; Qubes sentence | Fixed. Xen grounds first, in Xen's terms. The Qubes note follows in short sentences and says the stub domain reaches dom0 and other domains, not only its own target, so Xen's stub-domain exception (AGENTS.md 5.1) doesn't apply. Stefano cited for the format only. XSA-549 reference dropped. The mail uses "domain" throughout. |
| B5 | Workaround and check, PROOF_URL sequencing, reviewer list, refusal wording | Fixed. Workaround `fred=0` on the Xen command line; check `xl dmesg \| grep 'event delivery'` (the strings are in every serial log). PROOF_URL: the judge publishes the proof folder first and puts the commit permalink in its place (queue item note). Reviewer list from the final rounds. Refusal wording removed. |
| N1 | Opening prose of PLAN.md | Applied to the texts (the plan is internal). |
| N2 | Subject length and possessive | Fixed (69 characters, no possessive). |
| N3 | Table columns | Fixed: one vCPU, two PV domUs, PV dom0 to an unprivileged domU; two-vCPU and the other arms in one sentence. |
| N4 | From, Marek's address, plain text, DCO sentence, checks | Fixed. From `faycalbaklouti <uugzozefng@proton.me>`; Cc Marek Marczykowski-Górecki `<marmarek@invisiblethingslab.com>` (his address on 178 commits in xen.git `staging`); plain text wrapped under 75 columns; one sentence on why there is no patch; `style-check --kind mail --sec` and `--kind issue --sec`; `render_md.py` if its dependencies install. |
| Choice | 1(a) under the owner's rule, 2(a) tightened, 3(a), 7(a), `[sec:low]` | Taken as the decisions below. |

## Gemini 4 Carbon

Timed out at 900 s with no review (`ai-gateway_gemini_gemini-4-carbon.md` holds only its opening line). Not counted.

## Decisions

Recorded at the end of `PLAN.md`.
