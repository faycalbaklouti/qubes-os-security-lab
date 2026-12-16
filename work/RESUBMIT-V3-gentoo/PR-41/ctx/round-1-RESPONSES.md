# Round 1 responses (plan), author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (the only critique of this round). Its choice, option C, is kept.

## Blocking points

B1. The signature check ignores git's exit status.
Outcome: partly accepted. The rest goes to the tracker as its own item (C3.8 (c)).
- Accepted: the check now verifies the fully qualified `refs/tags/$tag`, which is the same ref whose signed name is read. One verification line serves both build modes.
- Not folded in: requiring git's exit status as well as the TRUST line. The base check uses the same pipeline (`stock-qubes.eclass:15`), so the gap is on `release4.2` already. This fix changes which tag gets judged, not how a signature gets judged. No case was shown where gpg reports full or ultimate trust while `git verify-tag` fails. Expired or revoked keys are the candidates, and git's own rule fails every result other than a good signature. Requiring it could also change which old releases still verify. So it goes to the tracker as an untested lead (TRACKER-NOTE-gentoo-eclass-exit-status.md) for the maintainer to weigh, not into this PR.

B2. Dropping the checkout comparison rests on an invariant that is too broad.
Outcome: accepted, fixed in the owner.
- DECISION.md was wrong to say "in every clone type". git-r3 stores an object ID instead of a symbolic ref when the commit is given as a hash or a date (`git-r3.eclass`, the `update-ref --no-deref` branch after the fetch). A user gets that with `EGIT_OVERRIDE_COMMIT_*` or `EGIT_OVERRIDE_COMMIT_DATE_*`.
- New design, as the critic suggested: in both modes the candidates are the tags on the checked-out commit (`git tag --points-at=HEAD`). For a release ebuild, a candidate counts only if the name signed inside its tag object equals the requested tag. That binds the signature to the checkout without a second verification path or a new variable.
- The proof adds a control where the checkout differs from the requested release (`EGIT_OVERRIDE_COMMIT_*` set to the v4.2.2 commit): stock accepts it, the fix refuses it.

B3. The proof stops at a stage3 container.
Outcome: accepted.
- The perf3bm bare-metal Qubes OS 4.3.2 host has the official `gentoo-minimal` community template installed. A throwaway qube from it runs the same Portage commands, with `/var/db/repos/qubes` replaced by each arm.
- Qubes on that host have no network, so git-r3 fetches from file:// mirrors set with `EGIT_MIRROR_URI`. The genuine mirror is a byte-identical clone of github.com/QubesOS/qubes-gui-common. The stage3 container keeps the github.com runs.
- Recorded: the source each run fetched from and the commit it checked out, the rejected sources, and the genuine installation. The consumer check compiles a program against the installed `qubes-gui-protocol.h` and prints its protocol minor version (6 in v4.2.2, 7 in v4.2.5). The genuine and live controls run on both stock and revised code.

B4. One fold with all decisive lines, and "shown in Portage" as narration.
Outcome: accepted.
- The body carries the bold Testing and verification spoiler, then one plain fold per run (stock, fix, reverted, regression), each with its command and decisive lines. The full logs go on the proof page.
- The opening states the demonstrated effect, without narrating the test.

## Non-blocking points

N1. Scope, and the claim that nobody reported the problem. Accepted. DECISION.md now says no report was found in the 2,000-issue dataset or this repository's PRs. The note asking the judge to change the queued #11387 issue edit stays.

N2. "Any tag on HEAD, as today" overstates compatibility. Accepted. Live ebuilds keep the stock policy exactly: the signed-name condition applies to release ebuilds only. FACTS.md says so.

N3. Cleanup and style. Accepted. No temporary keyring, no new diagnostics, no new variable.

N4. Test selection. Accepted:
- each run uses its own `EGIT3_STORE_DIR`;
- logs keep git-r3's "Fetching ..." and checkout lines;
- an unsigned annotated tag named `v4.2.5` is added as a control, to exercise signature rejection separately from name rejection.

N5. Commit subject, and the misread "95% single changes". Both accepted. The subject becomes `qubes.eclass: verify the requested tag and its signed name`. PLAN.md now says 95% of subjects use the `category/package:` prefix. The prefix is recorded as an adaptation of Gentoo's `<name>.eclass:` form, not a measured preference of this repository.

N6. Visible prose. Accepted:
- open with the attacker sentence;
- claim installation only where a run installed;
- the Manifest clause is dropped.
- The R4.3 availability claim was re-checked on 16 Dec: no Gentoo template in templates-community, templates-community-testing, templates-itl or templates-itl-testing (`template-repos-r4.3.log` in the proof folder). It stays in the facts with that evidence.

N7. Kind, references and reply. Accepted: `[sec:low]` kept, `Fixes QubesOS/qubes-issues#11387` just before the disclosure sentence, no reply.

`git diff --shortstat` against `b166e17`: before this round, e122cb9 gave 2 files changed, 81 insertions(+), 32 deletions(-). No code was written in this round. The new size is recorded in the patch round.
