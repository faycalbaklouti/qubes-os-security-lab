# RESUBMIT-V3-gentoo lane notes

Model this session runs on: Claude Opus 5.5 (anthropic/claude-opus-5-5; PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic).

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council qubes-maintainer-review 2026-12-16T03:32:44Z
  debe010d qubes-code-quality/SKILL.md
  05feccfa qubes-description-quality/SKILL.md
  bb48f5b4 clear-human-communication/SKILL.md
  cbac893b qubes-submission-council/SKILL.md
  988273c9 qubes-maintainer-review/SKILL.md
  43826fa9 qubes-code-quality/references/repos/qubes-gentoo.md
guide read: qubes-gentoo 2026-12-16T03:32:44Z (references/repos/qubes-gentoo.md, same content as STYLE-BUILD-CI/repos/qubes-gentoo.md on the lab host; family guide build-ci.md)

## PR-41 (QubesOS/qubes-gentoo#41)

Owner: `qubes_verify_sources_git()` in `eclass/qubes.eclass` (all 14 ebuild templates call it from `src_prepare`). The full four-line owner note is in PR-41/DECISION.md.

Duplication (C3.7), base `b166e17` / old head `e122cb9` / new head `08a4d7e`:
- `git verify-tag --raw ... | grep -q TRUST_`: 1 / 2 / 1
- GnuPG home cleanup: 0 / 5 / 0
- tag name read from the tag object: 0 / 2 / 1 (new: the signed-name check)

`git diff --shortstat` against `b166e17`: old head 2 files changed, 81 insertions(+), 32 deletions(-); new head 1 file changed, 8 insertions(+), 2 deletions(-). The diff shrank, and no round made it grow.

Review triage (C3.8), council item RESUBMIT-V3-gentoo-PR-41, critic GPT 6.3 Astra each round:
- Round 1 (plan): 4 blocking points. B2 and B3 were fixed in the owner and the proof. B4 was fixed in the text plan. B1 was split: the verify-ref part was fixed; the exit-status part is pre-existing, so (c) TRACKER-NOTE-gentoo-eclass-exit-status.md.
- Round 2 (patch): clean. Message-only changes; tree unchanged.
- Round 3 (shape): ship, tree 3a34d48e68638974edfc95607c21bf510a1679ee.

Checks:
- `bash -n` and shellcheck on eclass/qubes.eclass: clean.
- style-check --kind commit-msg: 0 failures, 1 warning. WARN prefix: `qubes.eclass:` follows Gentoo's `<name>.eclass:` form for eclass commits; an eclass has no category/package prefix, and the maintainer's own eclass commit (271ed79) used a topic prefix too.
- style-check --kind shape: 0 failures, 0 warnings.
- style-check --kind issue on the proof README: 0 failures, 0 warnings. The KSM state was taken out of the README because the check fails on KSM outside a timing or memory claim. It is recorded here instead: perf3bm dom0 /sys/kernel/mm/ksm/run = 0 before and after the run (SWAP.log lines of 04:12:55Z and 04:15:38Z). The test is not KSM-sensitive.

Proof environments:
- Qube e2e-rv3gentoo-portage on perf3bm (boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd), from gentoo-minimal, no netvm. It was created at 04:12Z and removed at 04:15Z (qvm-remove; qvm-ls count 0). No dom0 package, policy or global setting changed.
- Podman container rsv3-gentoo-proof on aws2 (docker.io/gentoo/stage3, digest sha256:fd13f4ff...). It was removed after the run, and the portage image was unmounted.

Writer runs (prose_writer.py, Claude Fable 5.1 both times):
- Run 1: the first draft. Its style-check had 1 failure: security-grounds, attacker not named by role.
- Run 2: written from an updated FACTS.md (attacker by role, "unmodified" instead of "genuine", one fold per run) and a clearer task. 0 failures.
