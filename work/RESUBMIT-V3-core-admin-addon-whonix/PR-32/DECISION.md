# PR-32 decision: keep the code, re-owned in this lane; new body only (pr-keep)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:35Z
guide read: qubes-core-admin-addon-whonix 2026-12-16T02:35Z (references/repos/qubes-core-admin-addon-whonix.md)
Lane model: Claude Opus 5.5 (`claude-opus-5-5`, PI_MODEL of this session), standing in for Fable while Fable access is constrained.

## State read

- PR QubesOS/qubes-core-admin-addon-whonix#32, open, head `94a3dc3df92456281ad5876870fd11b782f996b9`, base `main` `cc2b3689c8e0`, which is still upstream `main` (checked 16 Dec by clone). One commit, `qubeswhonix/__init__.py` +18/-0. 0 comments, 0 reviews, 0 review comments (snapshot and anonymous API, 16 Dec).
- Live body: 1222 words with folds (the guide's median for this repository is 12 visible words; contributors' median 40).
- Fixes QubesOS/qubes-issues#11308 (user report by emanruse, labels `privacy`, `C: Whonix`, `P: default`). Kind stays `[bug:mid]`: SEC-KIND-XFAM (Opus 5.5, 14 Dec) kept bug, maintainers labelled it privacy; nothing new changes that.
- No duplicate: our only submission for this is #32 itself (docs/submissions.md line 111); no other open PR on the repository.

## Code provenance

The patch was written on 10 Dec by the earlier local orchestrator session (published as tracker `patches/verified/full-tcb-20261210/04-qubes-core-admin-addon-whonix-11308-anon-timezone.diff`, commit b78e394e3). No model is recorded for it and that transcript is not on aws2. Under the brief, code without a transcript is rewritten in this lane. I derived the change again from the owner analysis below. The change I would write is the same as the PR's, line for line, so the tree stays `a19caf6a09053dc5ef4422205cb5c7fd04b3488d` and the commit stays. From here on, this lane (Opus 5.5) is the accountable author, and its transcript (/srv/lanes/RESUBMIT-V3-core-admin-addon-whonix/out.jsonl) holds the reasoning.

## Owner note (C1.2)

1. Owner: `QubesWhonixExtension`, the qubesd extension that already gives Whonix qubes their defaults (tags, netvm, default_dispvm, `gui-events-max-delay`). The feature lives on the template-less Whonix qube (TemplateVM, StandaloneVM); core-admin reads it with `self.features.check_with_template("anon-timezone", False)` in `create_qdb_entries()` (qubes/vm/qubesvm.py:3210), so AppVMs and disposables inherit it.
2. Existing helpers: `apply_tags_and_features()` (domain-add, domain-load, template change; already has the LocalVM and Kicksecure guards) and the two `domain-feature-set:whonix-ws/gw` handlers (the path a freshly installed template takes when its post-install hook advertises `whonix-gw=1`/`whonix-ws=1`). The `"gui-events-max-delay" not in vm.features` idiom keeps a user's value.
3. Siblings: `gui-events-max-delay` is set the same way (only if unset). The Kicksecure add-on skips Whonix qubes and this add-on skips Kicksecure qubes, so the extensions don't fight (Kicksecure #2).
4. Places this patch changes: one new helper `set_anon_timezone(vm)`; calls from `apply_tags_and_features()` (gw and ws branches) and from both feature-set handlers.

## Alternatives weighed

- Template side: since core-admin v4.3.45 (597a8586, Aaron Rainbolt) a qube may request `anon-timezone=1` through `qvm-features-request`. Whonix's post-install hook (qubes-whonix `etc/qubes/post-install.d/30-whonix-ws.sh`, a5f1775) doesn't request it, existing templates would have to run the hook again (updating the dom0 add-on alone doesn't do that; compare QubesOS/qubes-issues#10532), and that code is Whonix's, not this repository. adrelanos on QubesOS/qubes-issues#8381 (9 Jan 2025): "A change in https://github.com/QubesOS/qubes-core-admin-addon-whonix is probably required." So the add-on is the owner Whonix's lead named.
- Global default: rejected by marmarek on #8381 ("Most users prefer to see their local time").
- Set on every Whonix qube, AppVMs included: a per-qube feature would survive a template switch to Fedora and keep that qube in UTC. Setting only where there is no template avoids it.
- One call in `apply_tags_and_features()` behind a combined `whonix-gw or whonix-ws` test instead of one per branch: one more condition line for no behaviour gain; the helper is idempotent.

## Duplication counts (C3.7)

- `check_with_template("kicksecure", None)`: 1 place on base, 2 on head. The second is in the helper because the feature-set handlers have no Kicksecure guard and the helper must not set the feature where `apply_tags_and_features()` would skip the qube.
- `isinstance(vm, qubes.vm.LocalVM)`: 2 on base, 3 on head, for the same reason (feature-set path; repository rule from b967857, remote qubes are managed by their own dom0).
- `features[...] = True` only-if-unset idiom: one new use, same as `gui-events-max-delay`.

## Commits and tests

- The repository has no unit tests; CI runs pylint only (`.gitlab-ci.yml` `checks:pylint`). So there is no test commit to split out, and the one fix commit is already the whole change.
- pylint 4.2.0 with `PYTHONPATH=test-packages`: 10.00/10 on base and head; `black -l80 --check`: clean on both (this lane, 16 Dec).
- Commit message: style-check `--kind commit-msg` 0 failures, 0 warnings (2 low INFO notes, kept: the wording is clear). Author and committer are faycalbaklouti noreply. No trailers.
- `git diff --shortstat main pr32`: 1 file changed, 18 insertions(+). Unchanged by this lane.

## End-to-end proof

The 13 Dec proof (tracker `proofs/QubesOS__qubes-core-admin-addon-whonix__32/`, 866c754b, run and packaged by lane L5b on google/gemini-4-carbon) says its RPMs were built from `cc2b3689` and `94a3dc3d`. The installed file hashes show otherwise: "base" installed `__init__.py` f99d12da (the shipped 4.3.7 code, a844012), and "PR" installed 7a233c24, which is the PR patch applied to a844012 (reproduced here with `git apply`). `main` cannot be installed on Qubes OS 4.3.2: it needs `qubes-core-dom0 >= 4.4.1` (ef687eb). The run also covered only the domain-load path. Council round 1 blocked on the missing feature-set, StandaloneVM and disposable coverage, so a new run is needed (see PR-32/E2E.md). Its README is written in this lane by Claude, because Gemini may not write proof READMEs.

## Outcome

Kind `pr-keep`: code and commit unchanged, new body written by prose_writer.py from FACTS.md, disclosure line from these records. Shape round on tree `a19caf6a09053dc5ef4422205cb5c7fd04b3488d` is the last code review.
