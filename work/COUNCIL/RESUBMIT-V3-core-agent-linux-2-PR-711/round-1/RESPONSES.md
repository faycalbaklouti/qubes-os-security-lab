# RESUBMIT-V3-core-agent-linux-2-PR-711 round 1 (plan): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (Gemini 4 Neon, blocks submission, 3 blocking
points; GPT 6.3 Astra failed after 10 s). The critic chose code option 1 (commit d11c2dec, tree 326210b1). The tree is
unchanged by this round: 1 file changed, 11 insertions(+), 1 deletion(-) before and after.

## BLOCKING

1. The 14 Dec FACTS.md puts verification facts in visible prose and asks for the old model trailer. **Accepted.**
   This lane writes a new FACTS.md: verification facts (where it ran, results, Debian, untested Whonix, proof link)
   go to the bold Testing and verification fold, the trace lines to plain folds, and the trailer is the one-sentence
   disclosure. Nothing is copied from the old fact sheet without checking it against the logs.
2. One counts-only fold. **Accepted.** The count table moves into the bold fold; below it, one plain fold each for
   the released package, the commit, the control build, NetworkManager as trigger and the repository checks, each
   with the command and the decisive log lines.
3. Publishing w2b's proof folder unchanged. **Accepted.** The folder is copied into this lane's proof-for-publish
   and its README is edited: the `Models used:` line and the dated "revision of 14 Dec" wording go (the pipeline
   writes the per-step model table from the queue item's `models` field, which this lane fills from
   RESUBMIT-ATTRIB and the council records, including this round's critic).

## NON-BLOCKING

- Commit message wording (S2 subject, "happens", "client"): the tree must not change, but the message may, and
  the critic's reading is fair. I keep the message as it is: it passed `style-check --kind commit-msg` with 0
  warnings here, and the body sentences are clear for a maintainer. The PR body avoids those forms.
- Visible rationale: the ordering sentence (delete after loading) and the no-DNS-server case stay visible.
- Caller contracts and packaging: recorded in DECISION.md (conntrack is required by all three packagings:
  rpm_spec/core-agent.spec.in, debian/control, archlinux/PKGBUILD.in; callers keep exit 0/100/non-zero).
- Freshness: origin/main is still 573c5c05 (fetched 16 Dec 07:0x UTC); the snapshot of 06:16 UTC shows no comment
  by a person on #711. Re-checked before queueing.
- Disclosure wording: it will say what the AI did and that the runs were automated, with no claim of manual review.

## Decision

Code option 1 unchanged; text option 1 with the folds as above.
