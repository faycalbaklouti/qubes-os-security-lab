# DOCS-PROOF-QI4-20261221: proof page for the unchecked interrupt bind in Xen

The lane wrote one new tracker page, `proofs/xenproject__xen__pt-irq-device-intx-bounds/README.md`, for the finding "Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind". The queued Qubes OS issue for this finding (`JUDGE-QUEUE/items/XEN-QI-4-issue.json`, not posted yet) can link it instead of the raw trace. Nothing was pushed, posted, mailed or queued.

Deliverables in this folder: `docs.patch` (against the base in `BASE.txt`, 1 file changed, 121 insertions(+)), `FILES.txt`, `renders/`, `PLAN.md`, `NOTES.md`, this summary and `STATUS`.

## What the page says

| Section | Content |
|---|---|
| Lead | What breaks (Xen takes the PCI device and INTx numbers of a stub domain's interrupt bind unchecked, and each EOI then clears a bit of Xen's heap chosen by the stub domain), who the attacker would be on Qubes OS (the stub domain of an HVM qube with a PCI device, `sys-net-dm` or `sys-usb-dm` by default), the precondition (a QEMU compromise first, not shown), what was shown (a host crash, no code execution), status (no fix, no workaround), and the links: Trace 48 and the reference patch at commit `583df300`, Advisory 37, and why Advisory 37 keeps it below the QSB bar |
| Results | Two-row table, unpatched and patched, and the reading of RAX; a fold with the decisive lines of Trace 48 byte for byte (lines 201-206, 259-260, 460-465): the bind returning 0, the banner, RIP and RAX lines, the fatal trap, the patched run's -22 and the guest completing both EOIs |
| Test setup | Upstream staging `12bd238473c9` release build in a QEMU q35 virtual machine with KVM and emulated Intel VT-d, PVH dom0 and a PVH test domain with stub-domain rights, build IDs, date, KSM state (not recorded), and the Qubes OS check by reading only |
| Why it happens, The fix | The unchecked store and the release-build `ASSERT`, the reachable byte range; what the patch rejects, the R4.3 form `0012`, the harness check of the bound, and that no run of a real device bind on a patched build is recorded |
| Status on 21 December 2026 | Upstream branches, Qubes OS R4.3 and R4.4, the two reports without reply |
| Not tested | Qubes OS, a real PV stub domain with QEMU, a hardware IOMMU, anything beyond the crash |
| Steps and models | A folded table of every step with its date and model, `not recorded` where no record names one, then the one-sentence disclosure |

The model table sits in a `<details>` fold: `style-check` fails any model name outside the closing disclosure line or a `Models used:` line, and it masks folds (the approach of DOCS-999-ROOTCAUSE). The brief asked for the table at the end of the page, and it is the last section; only the disclosure sentence, which the checker requires as the last line, follows it.

## Facts and their sources

| Fact on the page | Source, checked by this lane |
|---|---|
| Decisive trace lines, build IDs, versions, date, test setup | `traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt` at `583df300` (identical to HEAD; the three excerpts compared byte for byte by script) |
| Reference patch and what it rejects | `patches/verified/xen-upstream-staging/staging-03-passthrough-pt-irq-bounds.diff` at `583df300` (unchanged since `403b958e1`, 10 Dec) |
| `0012` is the same change | `diff` of the changed lines of `s1-xen-boot/0012` and `staging-03`: identical apart from one line break |
| Attacker, boundary, precondition, what was shown, stub domain type | `XEN-QI-PRIO-20261221/FACTS-4.final.md` (priority judge), Advisory 37 |
| Upstream and Qubes status | `XEN-RECHECK-20261221/RECHECK.md` item 4; branch heads re-checked today with `git ls-remote`: xen.git staging `4d908c5ec8`, stable-4.19 `f671f965a5`, stable-4.20 `fd2ecf4e2b`, stable-4.22 `59e7e39179`, qubes-vmm-xen release4.3 `60777e8` and main `9b0525d`, all unchanged |
| Reports and no reply | RECHECK.md item 4 and FACTS-4.final.md; the xen-devel archive page msg00879 answers 200, from faycalbaklouti, 11 Dec 2026 20:46 UTC |
| Advisory 37's reason for staying below the QSB bar | Advisory 37 at HEAD, section "A stubdomain can bind an interrupt with out-of-range values" |
| Harness check of the bound (65,536 pairs, 128 accepted) | `verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md` |
| Review of 4 Dec: bug real in the source, code passes | `verification/verified-patches/saturation/reviews/16-opus-review-s1b-xen-15patches.md` |
| R4.4 rediscovery and its match to this finding | lane summaries XF44-0040 (lead X44-0040-01) and XV-005 |

No statement needed a correction: the page is new, and every status line was current today.

## Differences found in other documents (not changed here)

- Advisory 37 lists two hostile reviews in its review records, and its models line names Gemini 4 Carbon among the reviewers. The Gemini 4 Carbon review (`01-gemini-review-s1-xen-boot.md`) covers only the lock leak, `pvgrub2` and TrenchBoot items (S1-01 to S1-03), not this interrupt bug. The advisory as a whole is right, but for this finding only the Claude Opus 5.5 and Claude Fable 5.2 reviews apply, so the page lists only those.
- Advisory 37's lead says that none of its bugs was shown to be a security vulnerability under the Qubes threat model, while the queued issue carries `[sec:mid]` from the priority judge. The page states what was shown and where, and quotes the advisory's own reason for keeping the bug below the QSB bar. Whether the advisory needs an update once the issue is posted is for the orchestrator (D4.1a).
- The queued issue `XEN-QI-4-issue` links the raw trace as its proof. Once this page is published, the judge can point the issue at it.

## Not verified

- The models of the finding (4 Dec), of the patches `0012` (4 Dec) and `staging-03` (10 Dec) and of the booted test run (10 Dec): no record names one. Advisory 37's models line says "a model the records don't name", the S1B coverage ledger and the 10 Dec eligibility notes name none, and the run folders of that time are no longer on the lab host. The page says `not recorded`.
- The KSM state of the KVM host on 10 Dec: not recorded anywhere I found. The page says so, with the reason it doesn't change a crash result.
- The QEMU version of the test: not in the trace, so the page doesn't give one.
- Whether every stub domain on Qubes OS reaches the same path: the page relies on the priority judge's checked statement that the bind path doesn't depend on the domain type, and says Qubes OS was checked by reading only.

## Checks

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on the final README: 0 failures, 0 warnings. Its INFO prompts (all `[low]`): S3 "is compromised" (the subject is the topic, kept), W7 "It" at line 7 (it refers to Advisory 37, the subject of the sentence before), S2 "That range" (a two-word subject; the detector misreads the clause), W3 "did every step" (in the required disclosure sentence). The first draft had 16 FAILs: no closing disclosure sentence, model names in the visible model table and in a link path, and "nested lab". These were fixed by the closing sentence, the model table inside a fold, reference links for the review paths defined inside the fold, and a reworded setup sentence.
- `render_md.py --check`: 0 errors, 0 warnings. Earlier warnings were about long URLs in table cells, fixed with reference links.
- Screens looked at: desktop light and dark with folds closed, desktop light with folds open, phone light and dark in four segments each. Fixed after looking: a cramped results table on the phone (shorter labels, a "Bind returns" column) and a status table that scrolled sideways on the phone (the `security@` address in a code span, replaced by "the Xen security team").
- The three trace excerpts match lines 201-206, 259-260 and 460-465 of Trace 48 at `583df300` byte for byte, checked by script after every rebuild.
- Final hashes: `0142c689ada56dab` docs.patch, `aa7b36f9fb43abe6` README.md.

## Council

Two prose rounds on `docs.patch`, each with the README and three screenshots (desktop light, phone light, desktop with folds open) as context. `council.py` picked a critic of another family than the author (`anthropic/claude-opus-5-5`). The records are in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-PROOF-QI4-20261221/round-1` and `round-2`, each with its `RESPONSES.md`.

| Round | Cut critic and reader | Cuts | Reader | Result |
|---|---|---|---|---|
| 1 | openai/gpt-6.3-astra | 17: taken, with four reworded (the attacker sentence, "virtual machine", the fold summary, the test domain's role) and two sentences deleted instead of shortened | lead restated, 0 open points; its question on why Advisory 37 keeps the bug below the QSB bar got one sentence with the advisory's own reason | clean |
| 2 | openai/gpt-6.3-astra | 12: 5 accepted, 7 rejected (`sys-usb-dm` is part of the precondition, "rules out a bulletin" overstates the advisory, "VM", a noun stack, a lost pointer to the review, a lost untested-scope fact, the section heading) | lead restated, 0 open points; "Each build booted once." deleted at its request | clean |

The final page is round 2's input with the accepted cuts and that one deletion. A script checked it carries no wording the round didn't see, so no round 3 was run. `git diff --shortstat`: 123 insertions before round 1, 121 after round 1 and after round 2.

## Models

| Step | Model |
|---|---|
| Reading the sources, the records and the transcripts, the freshness checks, writing the page, the renders, the responses and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, thinking max). The writer gate fell back from Fable 5.2, whose access is constrained. The lane's transcript has only Claude Opus 5.5 assistant messages. The first attempt of the first turn was declined (a usage-policy or safety stop) and ran again on Claude Opus 5.5; no other model answered. |
| Council critic and reader, rounds 1 and 2 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |

## Lane rules

- skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality, qubes-submission-council, 2026-12-21T09:09:16Z, reloaded after the declined first attempt; no compaction after that.
- No subagents, no Matrix posts, no pushes, no JUDGE-QUEUE items. Council and render tools only.
- The tracker clone under `/srv/lanes/DOCS-PROOF-QI4-20261221/tracker` was deleted at the end.
