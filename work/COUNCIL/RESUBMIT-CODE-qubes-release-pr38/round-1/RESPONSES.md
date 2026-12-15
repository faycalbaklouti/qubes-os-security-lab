# Round 1 (plan): responses

Author: anthropic/claude-opus-5-5 (writer gate pick while Fable 5.2 is constrained). Valid critiques: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon. ai-gateway/gemini/gemini-4-carbon timed out after 900 s and wrote no review, so it counts as not done.

## GPT 6.3 Astra

B1. The `qubes-repo-devel` check runs five minutes before the removal. **Accepted, fixed in the owner.** The check moves into the deferred `systemd-run` command, so it runs right before `rpm -e`. The `%if` on `dist_version` stays at build time. Maintainers do it the same way: the key scriptlets in qubes-meta-packages (`qubes-repo-contrib`, dom0 and VM specs; fepitre, deeplow) run their `rpm -q gpg-pubkey-...` checks inside the deferred command. Test: the real `qubes-repo-devel` 4.3.9-1 (signed, from the R4.3 repository) is installed after the qubes-release update and before the timer fires, live and in the container.

B2. The verification can't establish every trust claim. **Accepted.** Live run on the release4.3 build, with the real 5-minute timer instead of starting the unit by hand: key set before and after each timer fires. The UpdateVM sends the devel build (must be refused), the R4.3 build and a Fedora 41 build (both must be accepted). The real `qubes-repo-devel` replaces the dummy. The claim for the R4.3 unstable key is limited to "kept in the database", unless a package signed with it can be found. Container runs of both branches' built packages, with one of the 11 old keys imported next to the new ones, show that the old line removes nothing and the new one removes each listed key that is present.

NB1. Keep one deferred loop and the existing bulk import. **Accepted** (already the plan): no import loop, no existence checks, no dynamic file names.

NB2. Positional shell form once the check moves into the timer. **Rejected.** The existing line and the maintainers' key scriptlets in qubes-meta-packages use a double-quoted `sh -c`/`bash -c` string with `\$` escapes (C2.1, nearest idiom). The deferred lookup needs one escaped `$(...)` in the `for` list, next to the escaped `\$k` the loop already needs. Gemini 4 Neon (NB1) recommends the same.

NB3. Keep `9f30ddd4` if devel evidence confirms it. **Accepted.** The container run of `main`'s build against the devel key set (every key file in `main` imported, as the installer glob does) must show `9f30ddd4` and `b8d0b898` removed and `1cbe626c` kept.

NB4. Keep the packaged key files, omit unrelated changes. **Accepted** (already). `rpm -qlp` of each build is compared with the stock build of the same branch.

NB5. Tighten the reason for rejecting A. **Accepted.** The image build reads key files from the source tree (`qubes-builderv2` `installer/Makefile:108`), so that reason is dropped. The remaining reasons: the `%install` filter drops the next release's key that qubes-dist-upgrade imports from `/etc/pki/rpm-gpg` (release4.2 ships `RPM-GPG-KEY-qubes-4.3-primary` for `qubes-dist-upgrade-r4.3.sh:377`), and it repeats the installer's job (anaconda#42). DECISION.md and PLAN.md are corrected.

NB6. The subject should describe the database change. **Accepted, in a different wording.** Subject: "Remove devel and community templates keys from rpmdb". It names the keys concretely, and "rpmdb" is marmarek's term in b2387d6 ("from rpmdb on update"). "unintended signing keys" doesn't say which keys. The body explains the missing-key behaviour and the devel exception.

NB7. Bare issue reference. **Accepted.** The commit ends with a bare `QubesOS/qubes-issues#11404`. The PR text links the installer companion.

NB8. Lead the PR text with the demonstrated effect. **Accepted for the prose step.** It is recorded in FACTS.md; this lane doesn't write the PR body.

## Gemini 4 Neon

B1. Synchronous `rpm -q` in `%posttrans`, and the 5-minute race. **Accepted, fixed in the owner** (same change as GPT B1). The 12 Dec live run showed that the synchronous query worked, but the race is real, and the deferred placement fixes both.

B2. The commit body wasn't planned, and the issue line was unresolved. **Accepted.** The body says why the two keys are in rpmdb, why dom0 needs neither, when the devel key is kept, and why keys are removed one at a time. The last line is a bare `QubesOS/qubes-issues#11404` (10 of 11 references in this repository's log are bare; neither PR alone fixes every install).

NB1. Keep the double-quoted form. **Accepted.**

NB2. Keep `9f30ddd4`. **Accepted** (see GPT NB3).

NB3. Imprecise reason for leaving `%install` alone. **Accepted** (see GPT NB5). Also noted: on `main`, `qubes-dom0.repo` names `RPM-GPG-KEY-qubes-$releasever-primary`, which is the devel key file on a devel dom0.

NB4. Verification gaps. **Accepted**, every item: (1) `main` build against the devel key set; (2) a partial old-key set, and `qubes-repo-devel` installed before the deferred command runs; (3) `b8d0b898` removal and the three kept R4.3 keys checked in each live arm; the patched package is installed with `dnf` from the local file, because the UpdateVM path refuses an unsigned package; (4) `rpm -qp --scripts` and `rpm -qlp` compared with the stock build on both branches.

NB5. Comments. **Accepted.** The comment above `remove_keys` now covers both kinds of key, one comment line explains the devel key, and one says why removal goes key by key and why the lookup is deferred.

NB6. Commit identity, signing, title. **Accepted.** Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Unsigned only in this lane; the judge signs the shape-reviewed tree. The title becomes the commit subject plus the tag; that goes into push.md and FACTS.md.

## Choice

Option B, with the deferred lookup. Both valid critiques chose B. See the end of PLAN.md.
