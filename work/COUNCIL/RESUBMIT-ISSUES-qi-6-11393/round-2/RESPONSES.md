# RESUBMIT-ISSUES-qi-6-11393, round 2 (plan, with the draft as context): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out).

## openai/gpt-6.3-astra

- B1, `--in-place` removes the original: accepted. "As a workaround, copy the PDF into your home directory before converting it. `--in-place` also avoids the error, but it removes the original instead of archiving it." (proof R2).
- B2, "Nothing is lost: the trusted PDF is complete" is unsupported: accepted, removed.
- NB opening subject: accepted ("The PDF converter writes the trusted PDF but then fails to archive the original when the PDF and the archive directory are on different filesystems.").
- NB scope: accepted ("This happens for a PDF in `/tmp`, which is a tmpfs in the Fedora 44 template, and for a PDF on a mounted ext4 image.").
- NB Expected: accepted ("The converter creates `/tmp/doc.trusted.pdf` and moves the original to `~/QubesUntrustedPDFs`, as it does for a PDF in the home directory.").
- NB D3a boundaries: accepted; the fold is labelled "Excerpt from the run with the shipped 2.2.1 package" and keeps the version and filesystem lines with `[...]`.
- NB cause: accepted ("The converter tries to archive the original with `Path.rename()`, which can't cross filesystems").
- NB scope and disclosure: kept; the review list names the critics with completed reviews.

## ai-gateway/gemini/gemini-4-neon

- B1, overbroad template and drive claim: accepted (see GPT NB scope); Debian and real USB drives aren't claimed.
- B2, plan and draft diverged, unmarked excerpt: accepted; PLAN.md's decision now matches the draft, and the fold is marked as an excerpt.
- B3, heavy subjects, passive mechanism, workaround sentence: accepted (see GPT B1 and NB above).
- NB steps: accepted ("In an app qube based on the default Fedora template:", then "Copy any PDF to `/tmp/doc.pdf`." and "Run `qvm-convert-pdf /tmp/doc.pdf`.").
- NB `--in-place` side effect: accepted (GPT B1).
- NB repetition and "The tool": accepted ("The converter then reports a failure, ...").
- NB Expected in one sentence: accepted.
- NB review list: accepted ("review by GPT 6.3 Astra and Gemini 4 Neon").

Decision: D1a with the corrected workaround and no unsupported assurance, D2a with a short subject and tested scope, D3a as an excerpt with versions and filesystems, D4 in active voice with the client.py permalink. Round 3 runs on the text.
