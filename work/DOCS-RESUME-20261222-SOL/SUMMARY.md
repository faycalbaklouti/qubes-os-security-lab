# Rebuild guide update

`RESUME.diff` is a partial draft against the live `ops/RESUME.md`. It
updates writer routing and VPN firewall ownership, and records the
source-clone inventories. The tracker checkout was not edited or pushed.

The draft excludes the Xen wave's tools and queue state for automated
vulnerability reproduction. The complete `RESUME.md` was not staged.

## Checks

- `git apply --check --unidiff-zero` accepted the diff against the live
  guide. No other text changed. The added lines contain no lab addresses,
  lab aliases, credential material, account numbers or costs.
- The two inventories name all 259 upstream clones after excluding the
  header and the separate `linux-next` entry. The existing `linux-next`
  clone uses the `blob:none` filter. No rebuild was run.
- `style-check --kind issue` did not pass: the unchanged guide had 250
  failures and 224 warnings, and the partial candidate had 261 failures
  and 211 warnings. The issue checker rejects exact model identifiers and
  operational paths required by this runbook. The remaining warnings
  concern unchanged text outside the requested sections. No rules were
  disabled or bypassed.
- Council round 1 returned `RESULT: clean (0 open reader points)`.
  It applied no cuts. The reviewed input and rendered cut are
  byte-identical to the staged diff. See `RESPONSES.md` for the
  reader's factual questions and the evidence behind the draft.

The clean reader test does not clear the failed style gate. This draft
is on hold, not a publication candidate.

## Model record

- Source checks, prose, and diff verification: GPT 6.2 Sol
  (`openai/gpt-6.2-sol`).
- Council cut and reader checks: Gemini 4 Neon
  (`ai-gateway/gemini/gemini-4-neon`, round 1).
