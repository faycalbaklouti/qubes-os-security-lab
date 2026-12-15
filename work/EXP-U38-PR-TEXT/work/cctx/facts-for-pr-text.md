# Facts the PR text must state: qubes-manager, "Show text from other qubes as plain text"

For the judge and the writer of the PR text. This lane did not write the PR text. Every fact below has its
evidence in this lane dir; the proof folder is `proof-for-publish/QubesOS__qubes-manager__escape-rich-text-qube-strings/`.

## Security grounds, for the first lines

| Ground | Fact |
|---|---|
| Attacker | A compromised UpdateVM (`sys-firewall` in a default install), or a compromised qube that holds a backup (the qube a backup is written to or restored from). |
| What they control | The text that qube sends to dom0: template descriptions and the error output of template queries (`qubes.TemplateSearch`, passed on by `qvm-template`), and the stderr of `qubes.Backup` and `qubes.Restore`. |
| Boundary | From that qube into the dom0 user session. Its bytes reach Qt's SVG and PDF image decoders in dom0 (Qt SVG 6.8.3, Qt PDF 6.8.3), which a qube can't reach otherwise. |
| Precondition | Default install, no unusual setting. The user selects an available template in the Template Manager, or a template operation fails there; or a backup or a restore with that qube fails, which the qube can cause. |
| What was shown | On Qubes OS 4.3.2 with the official `qubes-manager-4.3.25-1`: dom0 decoded and drew the qube's SVG image in six of the seven places and its PDF image in the template description. The `line-as-marker` SVG from Qt SVG's own tests killed `qvm-template-gui` with SIGSEGV in `libQt6Gui.so.6.8.3`. With the patched package all seven places show the text and the tool keeps running; with the official package again the images and the crash are back. |
| Not shown | Code execution in dom0. Nobody tried it, and the text must not suggest it. |

Proposed tag: `[sec:mid]`, as the verification lane rated it; the priority judge decides. Title: the commit
subject plus the tag, "Show text from other qubes as plain text [sec:mid]".

The crash input: it is the test row `line-as-marker` that Qt SVG's commit
https://github.com/qt/qtsvg/commit/e488f852fa18c2afc2842a88eff8f66ad4105a45 added with the fix for a bad cast
in `QSvgMarker::drawHelper`. Qt's advisory for CVE-2026-6210 describes such a bad cast in marker handling and
names 6.8.8 as the fixed version
(https://www.qt.io/blog/security-advisory-type-confusion-and-heap-buffer-overflow-vulnerability-in-qt-svg-marker-handling).
This lane could not open Qt's review server to confirm that the commit is the advisory's patch, so write
"matches the advisory", not "is the CVE's test file".

## The change

1. Seven places showed text from another qube as Qt rich text: the template description, the output of a
   failed template operation and the "Failed to fetch template list" box in the Template Manager; the
   "Backup error" box; the "Restore error!" box, the "Restore qubes" result box and the restore log.
2. One new helper, `utils.escape_for_rich_text()`, escapes the text and wraps it in a `pre-wrap` span. Six
   places call it. The failed template operation instead appends its red error line to the plain text the
   dialog already shows.
3. The "Failed to fetch template list" box is plain text with the official package too, because Qt guesses a
   message box's format from the first line and dom0 writes that line. The fix stops relying on the guess.
4. `git diff --shortstat origin/main`: 9 files changed, 141 insertions(+), 13 deletions(-). Outside tests and
   the two package lists: 24 added, 13 removed lines.

## What a user sees differently

1. Text from other qubes keeps its line breaks and spaces. A template description with several lines shows
   them; restore errors with several lines are no longer run together; text that looks like a tag is shown
   instead of dropped.
2. Real template descriptions are one line (the builder's spec sets `%description` to the summary:
   https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/qubesbuilder/plugins/template/template.spec#L31-L32).
   An installed template and two templates listed by the real `qubes-templates-itl` repository give identical
   pixels with both packages, so no new reference screenshots are expected for openQA.
3. A template operation that fails without any output no longer starts with an empty line.
4. The success paths are unchanged: a backup and a verify-only restore give the same screens (only size
   figures differ between runs).

## Tests

1. Four new tests, one per place the repository's CI can import (backup error box, restore error box,
   restore result box, restore log), each with a text with markup and an ordinary text. On `main` with only
   the test files: 4 fail, 4 pass. With the fix: 8 pass. Fix reverted: 4 fail, 4 pass. Mutations: helper
   without its span 8 of 8 fail, span without `pre-wrap` 5, every log record red 2. Fedora 44 and Fedora 41.
2. CI jobs on `main` with the fix, Fedora 44 and 41: pylint 10.00/10; 430 passed, 1 skipped (`main`: 422
   passed, 1 skipped); the screenshots job passes.
3. The three Template Manager places have no unit test: `qvm_template_gui` imports `qui`, which the CI job
   doesn't install. The live run covers them.
4. `qubesmanager/tests/test_restore.py` is new and is listed in `debian/install` and `rpm_spec/qmgr.spec.in`.
   Its header has no copyright line, like `test_firewall.py`; one line in the PR text should say so.

## Live test

1. Qubes OS 4.3.2 in a virtual machine (Xen 4.19.6 under KVM), dom0 with Qt 6.8.3 and PyQt6 6.8.1. The real
   tools on dom0's desktop, driven with mouse and keyboard input; whole-screen captures.
2. The package is `qubes-manager-4.3.25-1` rebuilt with the commit cherry-picked onto `v4.3.25-1` (the same
   added and removed lines, three context conflicts). `main` is 4.4.0 and needs
   `qubes-desktop-linux-common >= 4.4.0`, so its own package doesn't install on Qubes OS 4.3.2.
3. The UpdateVM and the backup qube ran stand-in services, installed as root inside those qubes.
4. Three runs: official, patched, official again; `rpm -V` clean before the first and after the last.

## Not tested

The package of `main` on a live system; the Debian package build; code execution in dom0.

## Other facts

1. No issue or PR covers this bug (qubes-issues and qubes-manager, open and closed, searched 14 Dec). There is
   no `Fixes` line.
2. Open PR QubesOS/qubes-manager#451 (not ours) also adds `qubesmanager/tests/test_restore.py` and touches
   `backup.py`, `restore.py` and `utils.py`. It conflicts with `main` already; whichever lands second rebases.
3. Our open PRs #484 to #487 in the same repository still apply on top of this commit.
4. Maintainers backport themselves. The cherry-pick onto `v4.3.25-1` is in `bundles/` in case they ask.
5. Model line: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude
   Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by the model that writes the PR
   text. `Written with AI assistance.` last.
6. The commit is unsigned. The judge signs it with `C639016166787AC6` and pushes only the tree
   `d9ac6b060d33fa877824d5f762662afb4c1da910`; signing changes the commit hash, not the tree.
