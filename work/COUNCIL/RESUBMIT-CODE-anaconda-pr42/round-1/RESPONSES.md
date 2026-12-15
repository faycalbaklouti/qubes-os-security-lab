# Responses, round 1 (plan), QubesOS/qubes-anaconda#42

Author of the plan and of these answers: anthropic/claude-fable-5-2. All three critics choose option B. The decision is recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

BLOCKING

1. The three-way test bypasses the post-script. Accepted. The container test now installs the built `anaconda-core` RPM, runs `ImportRPMKeysTask` with the packaged profile and then the packaged `50-qubes.ks` through Anaconda's own script class when the package ships it, and compares the exact key set (`keytest/keytest.py`). On the base build it fails with five keys on a 4.3 root, so a restored glob fails it. `test_profile.py` is out of the evidence. The R4.3 installs (stock ISO, branch build, pre-patch build) check the exact key set after every script has run and that the branch image has no `50-qubes.ks`.
2. Devel: the devel key alone misses a regression. Accepted in part. The devel check asserts the exact set (Fedora 41 and the devel host key) and records the one "Failed to import the GPG key." line; the R4.3 runs must show no import error. A devel ISO install (Qubes-devel.202612061907, stock and branch build) is planned when a KVM host has room. "Normal updates" on devel are checked as the two commands `qubes-receive-updates` runs (`rpmcanon`, `rpmkeys -K`) on a devel-signed package in the installed system, not as a full `qubes-dom0-update`, which needs a booted devel system with network.
3. First boot is untested. Rejected as a blocker, accepted as a check. Evidence that dom0's RPM keys play no part: marmarek's qubes-release commit 1d1a67f ("This one is needed here only when building installation image, qvm-template takes it later from repo-templates package"), `qvm-template install --nogpgcheck` in qubes-anaconda-addon `service/tasks.py:158`, and `verify_rpm()` in `qvm_template.py`, which checks against a temporary RPM database. New check: each installed system runs qvm-template's own `verify_rpm()` on the Whonix template RPM the installer copied, with and without the signature check. Initial setup as a whole is not run; FACTS.md names that as the limit. The update check is the receive-updates commands on an R4.3 build and a devel build of one package in each installed system. The full `qubes-dom0-update` path with the same three-key set was run on 12 Dec (tracker `live-e2e-qubes-release.log`) and is cited, not repeated.

NON-BLOCKING

- Reject A. Agreed: B.
- Fedora 41 literal, `$releasever` only for the Qubes keys, unstable key kept, #254 is a separate layer. Agreed; that is the diff.
- Reject C; "twice since then" overstates. Accepted: C is rejected, and the texts say "the community templates key was replaced for R4.3 and the devel key was added later".
- Three-file scope, `Source9` kept, builder job. Accepted. The `host-fc41` builder command is run on the final tree; if it can't run on our hosts, FACTS.md says so and gives the `rpmbuild -ba` result.
- "dom0 accepts any update package", "the devel repository is signed with the devel key". Accepted: the texts say what was observed (a devel-signed build passes the receive-updates checks on a stock install; all 18 sampled devel packages carry the devel key).
- Commit message. Accepted: new subject without a file prefix, no reference to `%posttrans` as the model, no co-author trailer.

## anthropic/claude-opus-5-5

BLOCKING

1. #254 and the split with #38 are missing. Accepted. PLAN.md's decision names both: #254 makes `qubes-receive-updates` check against the enabled repositories' keys, #38 cleans existing installs, #42 decides which keys a new install has in its RPM database, which rpm and dnf in dom0 and R4.3 systems without #254 still read. The commit carries the bare `QubesOS/qubes-issues#11404` line, since #42 alone doesn't close the issue. FACTS.md asks the judge to re-rate the priority with #254 in view and carries the one sentence for the PR text.
2. The tests never exercise what the keys are for. Accepted: `rpmcanon` and `rpmkeys -K` as `qubes-receive-updates` runs them, on a devel-signed and an R4.3-signed build of `qubes-rpm-oxide`, in each installed system.

NON-BLOCKING

- Cite b2387d6 for B. Accepted.
- The #999 quote has no link. Accepted: dropped; the two commits 7960cc5 and 9dc9cf4 carry the argument.
- Say why the post-script can go. Accepted: one clause in the commit message (the post-script predates the profile's list: 2018 against 2023).
- Say why `$releasever` replaces the literal. Accepted: one sentence in the commit message; the failed import of the missing devel unstable key goes into FACTS.md as the limitation.
- New commit message, subject without prefix. Accepted: "Import only the RPM keys that dom0 repositories use".
- S3/S6 and W7/W9 rewrites. Accepted in the new message.
- T7, "dom0 accepts any update package". Accepted: scoped to the receive-updates check.
- How the PR build enters the installer. Accepted: the stage-2 image is respun with the payload of the built RPMs; `inst.updates=` is not used because it can't remove a file.
- CI's `./qb` build. Accepted, as above.
- `test_profile.py`. Dropped.
- Item 4 "source only". Changed to the `verify_rpm()` check above; my installs stop at the end of installation.
- 18 of 4283 packages. Accepted: stated as a sample; the expectation rests on devel's repository files, which name the devel key.
- PR text. For the prose step: FACTS.md lists the order and the #254/#38 sentence; the title is retitled for B with the tag of #11404.

## ai-gateway/gemini/gemini-4-neon

BLOCKING

1. Two keys or three. Accepted: PLAN.md's decision weighs it. Three, because fresh installs have the unstable key today, `--enablerepo=qubes-dom0-unstable` needs it until #254 lands, and qubes-release's `%posttrans` imports it. The commit message says so in one sentence.
2. `test_profile.py` doesn't read Source1. Accepted: replaced by a check of the built `anaconda-core` RPM (file list: three post-scripts, no `50-qubes.ks`) and of `conf.payload.default_rpm_gpg_keys` loaded from the installed package through Anaconda's configuration code.
3. How the RPM enters the image, signature proof, three arms on the full pipeline. Accepted: respun stage-2 image, `packaging.log` lines for the imports, signature checks for packages signed with each of the five keys (the Whonix template on the installed disk covers the community templates key), and the three arms both in the container (task plus packaged script) and as installs.
4. Commit plan. Accepted: one commit replaces a068a9a; sentence-case subject under 60 characters without prefix or tag; body with what breaks, why the profile replaces the post-script and why the unstable key is listed; bare issue line; no co-author trailer; author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned for the judge.

NON-BLOCKING

- Spec template, tarball check, version files untouched. Done by `build/mkspec.sh` and `build/build-rpms.sh`; the diff touches no `version`, `rel` or changelog.
- First boot scope and PR body size. As above; the limit goes into FACTS.md.
- `data/profile.d/Makefile.am` doesn't install `qubesos.conf`. Checked (0 matches), noted in the decision. Devel expectation grounded in the repository files, and the missing 4.3 key on devel framed as matching them.
- Conflict with #43 and backport. Checked: the two branches merge cleanly (`git merge-tree`), and the commit cherry-picks onto `origin/release4.3` unchanged.
- D0 points in the plan's wording. Accepted for the texts that go out (commit message, FACTS.md).
