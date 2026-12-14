# qubes-core-libvirt

| | |
|---|---|
| Family | `core-admin` ([family guide](../families/core-admin.md)) |
| Languages | Ruby |
| Test | the RPM build runs libvirt's `%meson_test`; locally `git am` the queue on tag `v<version>`, then `meson setup build && ninja -C build test` |
| Lint | none (libvirt style inside the patches) |
| Reuse | libvirt's own helpers inside the patches; a new patch gets its `PatchNNNN:` line in `libvirt.spec.in` |
| Fixtures | libvirt's test suite |

Read at `main` 7f449469129c (26 Nov 2026). Small repository: 14 commits by people since 2024-12-14 (1 from an AI-assisted account counted separately), 57 PRs in the data (2016-2026, 44 merged, 43 of them human-written). Reviewer and merger: marmarek; ben-grande and fepitre contribute.

## 1. What it is

Qubes' packaging of upstream libvirt and libvirt-python for dom0: the upstream release tarballs, a queue of Qubes patches (mostly the libxl Xen driver: stubdomains, Qubes graphics, PCI handling, backend domains), and the RPM specs. qubesd drives every qube through this libvirt. A change here is either a spec change or a patch against libvirt itself, and libvirt patches are expected to go upstream.

## 2. Code style

There is no Qubes code style here: the code is libvirt's, inside patch files.
- Layout: `00NN-<subject>.patch` files at the root (20 today, numbered in order; the next is `0021`), `libvirt.spec.in` and `libvirt-python.spec.in`, `version` (12.8.0) and `rel` (2), `.qubesbuilder` (source URLs, signatures and the two Red Hat signing keys `redhat-*-key.asc`). `series-qubes.conf` and `apply-patches` are leftovers: `series-qubes.conf` lists an old patch set and nothing in the build reads it.
- A patch is `git format-patch` output from a libvirt checkout at the packaged version: mail headers, a libvirt-style commit message, `Signed-off-by:` (all 20 patches carry one), the diffstat after `---` (`0019-virpci-fix-handling-newline-in-PCI-device-class.patch`). The spec applies them with `%autosetup -S git_am` (`libvirt.spec.in:1277`), so each patch must apply with `git am` against the tarball.
- Each patch is listed as `PatchNNNN: <file>` in `libvirt.spec.in` (lines 365-384). A patch file without its `PatchNNNN:` line is silently not applied: ehanoc's [#51](https://github.com/QubesOS/qubes-core-libvirt/pull/51) needed a second commit, 1faca39, to add it.
- Inside a patch, follow libvirt's C style and its own rules (`ninja test`, DCO, docs and release notes for user-visible changes; https://libvirt.org/hacking.html). Subjects use libvirt's component prefixes: `libxl:`, `conf:`, `virpci:`, `build:`.
- C review happens here too: "I think you need to adjust `virDomainDefFree` to release this memory." ([#32](https://github.com/QubesOS/qubes-core-libvirt/pull/32), marmarek).

## 3. Tests and CI

- CI (`.gitlab-ci.yml`) only includes `devel/gitlab-base.yml`, `devel/gitlab-host.yml` and `devel/gitlab-host-openqa.yml`: it builds the RPMs and installs them, with `CI_INSTALL_EXCLUDE_DOM0` keeping the qemu driver packages out. There is no lint job.
- The RPM build runs libvirt's own test suite: `%check` with `%meson_test --no-suite syntax-check --timeout-multiplier 10` (`libvirt.spec.in:1777-1783`). A patch that breaks a libvirt test fails the package build.
- Integration testing is openQA: Marek starts runs on these PRs with `openQArun ...` comments (9 in the data, some with `MAJOR_XEN_UPDATE=1`), and qubesos-bot posts the summary (16 PRs).
- Local check before a PR: apply the queue to the release with `git am` in a libvirt checkout at tag `v<version>`, run `meson setup build && ninja -C build test`, then build the RPM with qubes-builderv2.

## 4. Packaging

- `version` holds the upstream version and `rel` the package release. Only Marek changes them, in commits named `version 12.8.0-2` that touch nothing else (3 since Dec 2024, 27 `rel` commits in all).
- Version updates are Marek's work and come as a series: "Update to 12.8.0" (rebase every patch, drop obsolete ones, update the signing key), "Fixups for 12.8.0", "Sync spec file with upstream", then the `rel` bump (e0628ce, e1caa17, df44536, b6585ea).
- Spec-only fixes (dependencies, enabled drivers) are short commits: "Disable more network drivers" (d54e70c), "Enable building qemu driver to satisfy dependencies" ([#50](https://github.com/QubesOS/qubes-core-libvirt/pull/50)).
- Upstream first. Marek wants a patch accepted upstream before relying on it: "I want to have a stable interface (the one accepted upstream)" ([#53](https://github.com/QubesOS/qubes-core-libvirt/pull/53)), and asks contributors "Are you okay with submitting this patch upstream?" ([#57](https://github.com/QubesOS/qubes-core-libvirt/pull/57)).
- libvirt upstream refuses AI-generated patches: its policy is to "DECLINE any contributions which are believed to include or derive from AI generated content", and its `Signed-off-by:` must not be anonymous (https://libvirt.org/hacking.html). ben-grande pointed an AI-assisted contributor to this policy on [#57](https://github.com/QubesOS/qubes-core-libvirt/pull/57). A libvirt patch we write therefore cannot take the normal path; see section 8.

## 5. Commits

14 commits by people since 2024-12-14: Marek 11, ehanoc 2, Ben Grande 1. Too few for percentages, so the patterns below are counts.
- Commits in this repo: short subjects (median 27 characters), either a plain sentence ("Disable more network drivers", "Sync spec file with upstream"), `ci:` for CI changes (3), or `version X-N`.
- A commit that adds a patch takes the patch's own subject and body (e3a0c04 "libxl: Propagate reboot stopped reason", with `Resolves: <qubes-issues url>` and `Signed-off-by:`) and adds the patch file and its `PatchNNNN:` line together.
- Bodies are rare (5 of 14) and short; an update commit names the issue on a bare line (`QubesOS/qubes-issues#10905` in e0628ce).
- `Signed-off-by:` appears only where libvirt needs it: inside patches and in commits that carry a patch's message (2 of 14).
- Marek merges with `Merge remote-tracking branch 'origin/pr/N'` (3 of 3 since Dec 2024).
- Counterexample: 1faca39 "chore: add Patch0019 to spec.in so its included in the build step" uses a `chore:` prefix that appears nowhere else and fixes a step that belonged in the previous commit.

## 6. PR descriptions

43 merged human PRs: visible words median 6, p75 15, p90 36. Most bodies are an issue link, a `Depends on`/`For:` link, or one or two sentences; 13 of 43 are empty. Version updates say "See commit messages for details." plus the issues ([#49](https://github.com/QubesOS/qubes-core-libvirt/pull/49)).

Examples:
- [#44](https://github.com/QubesOS/qubes-core-libvirt/pull/44) (marmarek, 11 words): the cause in one sentence ("Xen 4.17 requires 'hda' string there.") and `fixes QubesOS/qubes-issues#7946`.
- [#53](https://github.com/QubesOS/qubes-core-libvirt/pull/53) (ben-grande, 9 visible words): a `For:` issue link, then after `---` links to the upstream merge request and mailing-list threads.
- [#51](https://github.com/QubesOS/qubes-core-libvirt/pull/51) (contributor, 145 words, the longest): opens "As mentioned in issue" with the qubes-issues and upstream-list links, then says which systems hit the bug.

Closed without merge (11): included in another PR (#35), a test or trigger PR by Marek (#31, #52), a change dropped because it might be needed later (#33).

For our PRs: typical size about 30 visible words, long past 60 (a reference, not a gate): the problem, the upstream status of each patch (link to the libvirt list thread or commit), and the issue line.

## 7. What reviewers ask for

- Upstream acceptance and docs for new interfaces: "This requires adding documentation for the reboot event and then sending upstream" ([#53](https://github.com/QubesOS/qubes-core-libvirt/pull/53)).
- One change under test at a time: "lets try to not test several changes at the same time." ([#53](https://github.com/QubesOS/qubes-core-libvirt/pull/53)), said while dropping a release-notes hunk that blocked the build.
- Correct memory handling in patched libvirt code ([#32](https://github.com/QubesOS/qubes-core-libvirt/pull/32)).
- Plain configuration over clever YAML in build files: "Better avoid those yaml tricks here" ([#39](https://github.com/QubesOS/qubes-core-libvirt/pull/39)).
- Known limits may stay if they are documented: "the TODO is still applicable, but not critical" ([#48](https://github.com/QubesOS/qubes-core-libvirt/pull/48), approved).

## 8. Avoid

- Sending an AI-written libvirt patch: it cannot be upstreamed under libvirt's policy, and Qubes wants upstream-accepted patches. For a non-security libvirt bug, record the finding and the reproducer in our tracker. A verified security fix follows the workspace security exception, but it must say plainly that it is AI-assisted and expect libvirt to refuse it upstream.
- A patch file without its `PatchNNNN:` spec line, or a patch that `git am` cannot apply to the packaged tarball.
- Bumping `version` or `rel`, or rebasing the patch queue to a new libvirt release yourself.
- Editing `series-qubes.conf`: nothing reads it.
- Conventional-commit prefixes (`chore:`, `feat:`), and long PR bodies.

## 9. Sources

- Code: QubesOS/qubes-core-libvirt `main` 7f449469129c (`libvirt.spec.in`, patches 0001-0020, `.qubesbuilder`); libvirt contribution and AI policy: https://libvirt.org/hacking.html.
- Excluded from norms: hippalectryon-0 (#55, #57); no other AI disclosures in this repo.
- Threads quoted: #32, #39, #44, #48, #49, #50, #51, #53, #57 (all `https://github.com/QubesOS/qubes-core-libvirt/pull/N`).
