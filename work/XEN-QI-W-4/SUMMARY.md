# XEN-QI-W-4: new qubes-issues issue for the unchecked PCI interrupt bind in Xen

Result: one `new-issue` item is queued for QubesOS/qubes-issues at `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-QI-4-issue.json` (sha256 b050165fbe0e69d0244ea1ec5387f1981996019bbf7c27e002a429871b5e1449). Nothing was posted.

| Field | Value |
|---|---|
| Title | `Compromised stub domain can corrupt Xen memory through an unchecked interrupt bind [sec:mid]` (the priority judge's title, unchanged) |
| Template | Bug report (Markdown template), which gives P: default and matches the `:mid` tag |
| Body | `/srv/qubes-lab/runs/completion-20261212/XEN-QI-W-4/planned/body.md`, sha256 5d3a61305b3620b73180f3e80d38da51105345e0f20c3c8bcde7fc7ca8fe3f7c, council round 3's cut text byte for byte |
| Facts | `XEN-QI-W-4/FACTS.md`, sha256 11a17d5befe2bffa07a04331f0aba8357cad8cbe2f44fb64bb0c5d9946273fc3, equal to `XEN-QI-PRIO-20261221/FACTS-4.final.md` |
| Priority row | `/srv/qubes-lab/runs/completion-20261212/XEN-QI-PRIO-20261221/PRIORITY.tsv`, item 4 |
| Proof | the brief's trace 48 permalink, written into the body as is (no placeholder, no proof-for-publish folder) |
| @ben-grande | not mentioned, as the brief says |

## Security grounds

A compromised QEMU in the device-model stub domain of an HVM qube with a PCI device (the default `sys-net` and `sys-usb`) controls the PCI device and INTx numbers of its interrupt binds. Xen stores out-of-range values unchecked, and each end-of-interrupt from the guest then clears one bit the stub domain chose, up to 159 bytes past `hvm_irq->pci_intx`, so the stub domain crosses its isolation into Xen's heap. Precondition: a QEMU compromise first (not demonstrated), PCI passthrough, and a release build, which Qubes ships and where the only range check, an `ASSERT`, is compiled out. Shown on upstream Xen staging 12bd238473c9 (release build), not on Qubes OS: two EOIs cleared bit 63 of the `hvm_irq->dpci` pointer and Xen died with a fatal `#GP`. Only a crash was shown, no code execution.

## Duplicate check

No duplicate (lane notes, 07:58 UTC): the tracker's `docs/submissions.md`, the judge queue's items, claimed, done and held entries, the GitHub snapshot taken at 07:41 UTC and two anonymous searches of QubesOS/qubes-issues have no issue or PR of ours for this bug. FACTS.md records the priority judge's own qubes-issues search (#3518, #5445 and #1659, closed and unrelated). One queue item matched the keyword grep: `items/EXP-U39-XEN-FABLE-mail-09.json`, a mail to security@xenproject.org. I read only its kind and target. It is another channel, not a qubes-issues duplicate.

## Steps and the models that did them

| Step | Model | Record |
|---|---|---|
| Facts, priority and title | priority judge lane XEN-QI-PRIO-20261221 | its own record |
| Finding, test run (trace 48) and reference patch | earlier audit lanes | their records (FACTS.md carries the evidence, not their models) |
| Duplicate check and PLAN.md | anthropic/claude-opus-5-5 (this lane) | `NOTES.md`, `PLAN.md` |
| Issue text, first draft | anthropic/claude-opus-5-5 through `prose_writer.py` | `/srv/prose-writer/XEN-QI-4-issue/MODEL.txt`, `drafts/body.writer.md` |
| Issue text, edits before council round 1 | anthropic/claude-opus-5-5 (this lane) | `drafts/body.round1-input.md`, `NOTES.md` |
| Council rounds 1 to 3, cut critic and reader | openai/gpt-6.3-astra | `COUNCIL/XEN-QI-4-issue/round-{1,2,3}/SUMMARY.md` |
| RESPONSES.md, style check and queue item | anthropic/claude-opus-5-5 (this lane) | the round folders, `checks/style-issue.txt` |
| Refusal fallback | anthropic/claude-opus-5-5 declined the first attempt of this lane's turn, and the turn re-ran on anthropic/claude-opus-5-5 | the transcript has 159 assistant messages, all anthropic/claude-opus-5-5 |

The body's last line names the same models: "Written with AI assistance: AI tools analysed the code, ran the test on upstream Xen and wrote the reference patch, and Claude Opus 5.5 wrote this text with a review by GPT 6.3 Astra."

## How the text was made

1. `PLAN.md` chose a full six-heading report with the grounds and their limits first, and left out the advisory 37 link (its folder name says "outside threat model" and it bundles other bugs) and the earlier QSB numbers.
2. `prose_writer.py` wrote the draft from FACTS.md and the plan's task line. Before the council I fixed five things in it. "Inside a nested lab" became the tested Xen commit and the emulated VT-d VM. The PVH test-domain limitation was added. Expected now names its source, the range in Xen's own `ASSERT`. The branch heads are stated as FACTS.md states them. The `msg00879` and contributor-guide section refs were added. I also cleared the warnings of a first style check.
3. Council round 1 was clean (9 cuts). Its cut left one sentence starting in lower case, so round 2 reviewed the exact text with that letter fixed. It was clean (8 cuts), but its cut changed "the same" into "identical" for the four Xen branch heads, which FACTS.md doesn't support (it records a 3 Dec staging commit in this code). I corrected that sentence, and round 3 reviewed it: clean (4 cuts). The queued body is round 3's cut text with nothing restored or changed. Each round folder has its RESPONSES.md, on aws2 and on the lab host.

## Style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "<title>" --sec` on the exact body: 0 failures, 2 warnings, both on the sentence about Xen's contributor guide.

- S6 long sentence: a false positive. The checker reads "21 Dec." as an abbreviation and joins a 6-word sentence with the next one (27 words), and neither is long on its own.
- W12 possessive: the sentence has two possessives ("Xen's contributor guide", "a stub domain's privileges"). The second came from round 2's last cut, and an edit now would need a fourth council round, which the council caps. It stays, because it reads plainly and changes no fact.

## For the judges

- As the brief asked, this lane read only FACTS.md. No proof page, log, source file or advisory was opened, so the links and the facts on the linked pages are yours to check: trace 48, the reference patch, xen-devel `msg00879` and section 5.1 of the contributor guide (`AGENTS.md` in xen.git staging).
- The body claims a live result on upstream Xen but has no trace fold, because FACTS.md quotes no verbatim trace lines. If you want the decisive lines folded under Additional information, they come from trace 48, and that change needs its own review by another model family.
- The council judged the body. The title is the priority judge's, unchanged, and the style check found no problem with it.
