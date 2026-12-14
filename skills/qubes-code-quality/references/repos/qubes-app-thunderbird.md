# qubes-app-thunderbird

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | JavaScript |
| Test | none; install the built package in a template and use it in Thunderbird |
| Lint | none in CI |
| Reuse | follow the existing extension code |
| Fixtures | none |

Read at `main` 1a30e78ce545 (2026-11-10). Data: 19 PRs (Apr 2018 to Nov 2026; two AI-assisted, including the open rewrite [#19](https://github.com/QubesOS/qubes-app-thunderbird/pull/19)) and 80 commits since 2011; the last human code change is from 2022. Shared rules are in the family guide; this file lists the repository's own facts.

## 1. What it is

The "Qubes Attachments" Thunderbird add-on (`thunderbird-qubes`): attachment actions that open a file in a disposable or send it to another qube, by running the Qubes RPC client tools on a temporary copy. It is a legacy XUL add-on (`manifest.json.template`: `"legacy": {"type": "xul"}`, `strict_min_version` 68.0). A WebExtension/MailExtension rewrite is open as an AI-assisted PR ([#19](https://github.com/QubesOS/qubes-app-thunderbird/pull/19)); marmarek merged the README noting it "will need an update once [#19](https://github.com/QubesOS/qubes-app-thunderbird/pull/19) is merged". Any new work should be checked against that PR's state first.

## 2. Code style

- `chrome/content/qubesattachment.js` (115 lines): an object literal `var qubesattachment = { init: function() {...}, doOpenAttachment: function(action, currentAttachments) {...} }` using XPCOM (`Components.classes[...]`, `nsIProcess.runAsync`) and temporary files that are removed in the process observer. The indentation is irregular (2, 4 and 8 spaces; one tab), lines run to 164 characters, and there is an old commented-out block. Match the function you touch; don't reformat.
- `chrome/content/*.xul`, `chrome/locale/en-US/qubesattachment.dtd` (user strings) and `chrome/skin/qubesattachment.css`. New UI text goes into the DTD.
- Attachment names come from the e-mail and are untrusted. Path separators are replaced before a temporary file name is built (`32538fe` "Replace path separators in attachment names"). Any new use of a name needs the same treatment.

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the r4.1 and r4.2 VM templates (no r4.3 yet). No tests.
- Check a change by installing the **built package** in a template and using it in Thunderbird: open an attachment in a disposable and send one to another qube. m-v-b's [#6](https://github.com/QubesOS/qubes-app-thunderbird/pull/6) fixed a file missing from the packages after testing only a hand-zipped XPI.

## 4. Packaging

- RPM `rpm_spec/thunderbird-qubes.spec.in` (noarch, `Requires: thunderbird >= 68.0`). Debian `thunderbird-qubes`, with `qubes-thunderbird` as a transitional package (`Replaces`/`Breaks` `<< 2.0.7`, unman's [#17](https://github.com/QubesOS/qubes-app-thunderbird/pull/17) "Rename Debian packages for consistency"). No Arch.
- `manifest.json` is generated from `manifest.json.template` with the version (`Makefile` target `manifest.json`). Generated files belong in the spec's `%build` section (marmarek on [#1](https://github.com/QubesOS/qubes-app-thunderbird/pull/1): "it should be in `%build` section"). A new add-on file must be listed in the packaging ([#6](https://github.com/QubesOS/qubes-app-thunderbird/pull/6)).
- `version` and `debian/changelog` are marmarek's (`version 2.0.8`).

## 5. Commits

- Whole history (79 non-merge commits): subject median 28, p90 54 characters; 42% prefixed; 27% with a body.
- Examples: `Replace path separators in attachment names`, `debian: fix version in Replaces/Breaks headers`, `Rename Debian packages for consistency`.

## 6. PR descriptions

- Merged norm PRs: 17, visible words median 6 (p75 17); the six human PRs have a median of 27.5. Examples: [#5](https://github.com/QubesOS/qubes-app-thunderbird/pull/5) (m-v-b), the broken preference before the fix in three lines; [#2](https://github.com/QubesOS/qubes-app-thunderbird/pull/2) (m-v-b), which releases it was tested on and which not.
- No PR in the norm set was closed unmerged.

## 7. What reviewers ask for

- Compatibility claims checked against the declared minimum version ([#3](https://github.com/QubesOS/qubes-app-thunderbird/pull/3): "Does it work also on older thunderbird versions").
- Correct spec sections for generated files ([#1](https://github.com/QubesOS/qubes-app-thunderbird/pull/1)).
- From the family: the issue reference and a test in a real qube (the family guide).

## 8. Avoid

- Patching the XUL add-on in ways that conflict with the open MailExtension rewrite without checking [#19](https://github.com/QubesOS/qubes-app-thunderbird/pull/19) first.
- Building file paths from attachment names without sanitizing them; leaving temporary copies behind.
- Version or changelog edits.

## 9. Sources

- Code: `main` 1a30e78ce545.
- Commits: whole history, data/commits-qubes-app-thunderbird.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-thunderbird.jsonl, 19 PRs); data/prs-qubes-app-thunderbird.csv.
