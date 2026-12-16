# Push instructions for the judge: QubesOS/qubes-core-agent-linux#712 (RESUBMIT-V3, 16 Dec 2026)

Security grounds, in the body's first lines: an attacker who controls one of the template's update mirrors can get a package
installed as root in a community Arch Linux template, and it then runs in every qube based on it, because pacman trusts a
master key whose secret part ships in the public template package; a qube based on the template can also read the key.
Precondition: a community Arch template built since qubes-builder-archlinux f077e5e (January 2021), its clones and
standalones (opt-in). Shown on Qubes OS 4.3.2 with the published template 202608190001: installed before the upgrade,
refused after it. The tag stays `[sec:high]`.

## What is pushed

| | |
|---|---|
| Bundle | `PR-712/qubes-core-agent-linux-712.bundle`, ref `refs/heads/fix/arch-pacman-keyring-remediation`, prerequisite main `573c5c05`, sha256 `a18367426a950977c0b9ca74d575231b78f8e97962f1c0e68719dfe76a0dd4c3` |
| Commit (unsigned) | `b073a3fa25c0595a4b804cb6096bf209a613c0a4` |
| Tree, as reviewed in the shape rounds | `a65edfa3e1f2797cc69a39ff010731d0e4d99625` (also the tree of w2b's `d2ff8498`; only the commit message changed: "Keys added by hand in a running template stay valid.") |
| Replaces | the PR's only commit `ba4c3a6e` (4 files, +740 -1, by Gemini 4 Neon) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Body | `PR-712/body.md`, sha256 `381710f93dd80860db63cbf17ec50c752f7b1acf55d02a8a2bdbec5945c1121b` |
| Title | `PR-712/title.txt`: `archlinux: stop trusting the published pacman master key [sec:high]` (the new commit subject; the tag is unchanged) |

## Steps

1. Re-read the PR. Expected: open, head `ba4c3a6e`, no review or comment by a person (snapshot of 23:51 UTC, 15 Dec: only
   Codecov). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/` as
   `proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/` and replace `PROOF_URL` in `body.md` with its README
   permalink; record the body's new sha256.
3. Fetch the bundle, check the tree and the identity, sign (tree unchanged), and push with
   `--force-with-lease=fix/arch-pacman-keyring-remediation:ba4c3a6ed88c3fb2728e885ad72536b93f34971c`.
4. Set the title from `title.txt` and the body from `body.md`. No comment on the PR. Our comment of 11 Dec on
   QubesOS/qubes-issues#11350 describes the old four-file version; whether to edit it is a separate decision, not in
   this item.

## Records

- Decision: `PR-712/DECISION.md` (reuses the w2b rework: its plan, six council rounds and live proof hold for this tree);
  facts: `PR-712/FACTS.md`.
- Shape rounds on tree `a65edfa3`: `COUNCIL/RCALW2B-712/round-6/` (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon: ship) and
  `COUNCIL/RV3CAL-712/round-1/` (GPT 6.3 Astra: ship; its one wording point is fixed in the commit message).
- Prose: `body-r1.md` (prose_writer, Claude Opus 5.5, plus the disclosure and one lead fix for the grounds check), council
  `RV3CAL-712-PROSE` round 1 (cut by GPT 6.3 Astra, 11 cuts; reader restated the lead: clean), then `body.md` = the cut text
  with the "I showed this on Qubes OS 4.3.2 with the published template" clause restored (security grounds).
- Checks: `./run-tests` 35 OK and CI's shellcheck line on main and on the tree (`ci/logs/pr712-d2ff8498.txt`, same tree);
  `style-check --kind pr-body` 0 failures (`PR-712/style-check-body.txt`); the proof README 0 failures.
