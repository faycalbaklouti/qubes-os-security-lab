# DOCS-PROOFS-05-A2: plan for the 26 proof READMEs

## Problem

The 26 proof READMEs under `proofs/QubesOS__qubes-core-{agent-linux,agent-windows,qrexec,qubesdb}__*/` are what upstream PRs, issues and mails link to. A reader arrives to check one claim. Since the earlier lane DOCS-PROOFS-05 stopped on 15 December, 16 of these PRs were revised and now link newer records, one PR was closed, five pages were changed on `main`, and the pipeline added per-step model sections. The pages must say first what was shown, and right after that whether they are still the record the upstream item links.

## Options

A. Start again from the pages on `main`.
B. Reuse the earlier lane's rewrite (shape: lead with the result, then status, Result, how it was tested, environment, not covered, model line), which went through seven critique rounds and ended without a blocking point, and update it to the current facts. Rewrite the five pages that changed on `main` in the same shape.
C. Like B, but also restructure every table into lists.

## Trade-offs

- A throws away vetted text and repeats the earlier rounds' findings.
- B keeps the vetted text, but every status line needs a new check against today's sources, and the five changed pages need care so the protected model sections stay byte for byte.
- C helps phones but hides comparisons a table shows at a glance.

## Choice: B, with tables kept where they fit a phone

- Status after the lead on every page: open, revised, closed or not sent, with the date, the current head and a link to the newer record the PR description links. Sources: GitHub snapshot, the posting queue's done and held notes, the newer records.
- A page that records an earlier head says so in its title (as the pages applied today by DOCS-PROOFS-01-A2 do).
- Refuted claims get a visible correction (qrexec#261), never a silent removal.
- The protected `<!-- models: ... -->` sections stay byte for byte. The closing lines go after them: `Models used: ...`, then the disclosure line. Three pages that already had the sentence form of the disclosure keep it.
- Test models from the attribution file of 16 December where it names the lane's model.
- Tables measured at 390 px. Long code strings move from cells to the sentence below; script-printed per-run tables stay unchanged inside their folds.
- Checks per page: fact guard against `main` (fences, numbers, hashes, code spans, URLs, links), `render_md.py --check`, `style-check --kind issue` (with `--sec` on the seven pages whose upstream item is `sec`), renders at desktop and phone width.

Evidence for the readers' preference: unman, "The user facing material should be at the head" (https://github.com/QubesOS/qubes-posts/pull/146); lists or prose where a table renders badly on mobile (https://github.com/QubesOS/qubes-doc/pull/1589); ben on verbose AI descriptions (https://github.com/QubesOS/qubes-core-admin/pull/905); the earlier lane's council rounds 1 to 7 (COUNCIL/DOCS-PROOFS-05).
