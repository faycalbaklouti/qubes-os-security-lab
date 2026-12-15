# REV-2071-DEEPLOW lane notes

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-15T21:26Z
guide read: no guide exists for freedomofpress/securedrop-workstation under qubes-code-quality/references/repos/ (checked 21:27Z); read the repository directly instead: pyproject.toml (ruff line-length 100, rule set), Makefile (lint = check-ruff mypy shellcheck zizmor semgrep; test-local = pytest tests), .github/workflows/ci.yml (lint, build-rpm + reprotest, local-tests in quay.io/fedora/fedora:41), .github/PULL_REQUEST_TEMPLATE.md (Fixes / Test plan / Checklist), tests/conftest.py (load_non_standard_module), tests/test_submission_key.py 2026-12-15T21:40Z
writer model: anthropic/claude-opus-5-5 (writer gate: Fable 5.2 constrained, see family.note)

## State (21:30Z)
- PR freedomofpress/securedrop-workstation#2071 open, head 9f77268572f429ade6700db11b90accdf7d8682e (fork faycalbaklouti/securedrop-workstation, branch fix/usb-mount-path-with-spaces), base main b7f8edbd553f; upstream main now c114b659 (only securedrop_manage/main.py changed since base, so no rebase).
- One commit, author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no Signed-off-by (the repository's commits carry none; no DCO check in CI).
- Review 6357887766 CHANGES_REQUESTED by deeplow 19:01:38Z, two inline comments 4934868978 and 4935089453 (reply to the first). No issue comments, nothing after the review (timeline read 21:31Z).
- JUDGE-QUEUE: nothing for #2071 in items/claimed/done/held. The only securedrop-workstation items are R3-securedrop-workstation-2070-pr-link (held, a different thread) and EXP-U37-ver-sdw-usb-composite-keyboard (different topic).

## What deeplow asked (C6.3)
One sentence: drop the UTF-8 decoding (they will document ASCII-only drive names; dom0 parsing goes away with #2025), keep the shlex.quote / startswith fix, and fail on bad paths as in his sketch (strict ASCII decode raising SubmissionKeyException("selected folder path is not ASCII"), then refuse anything outside printable ASCII with SubmissionKeyException("selected folder path has control characters")).
- Asked for: remove UTF-8 decode; keep check-before-quote; add his two checks.
- Not asked for: the unmount message fix (stays as it is in the PR, he didn't comment); any docs change (nathandyer); any change to tails_import or other callers.

## Owner note (C1.2)
1. Owner: copy_pub_key_to_usb() in files/securedrop-submission-key.py; it is the only dom0 code that receives the folder path from vault's qubes.SelectDirectory, decodes, checks, quotes and prints it.
2. Existing helpers: SubmissionKeyException (main() prints it as "Error: ..."), shlex.quote (already used); tests: tests/test_submission_key.py with conftest's load_non_standard_module.
3. Siblings: no other run_service_for_stdio / qubes.SelectDirectory consumer in the repository (grep 21:41Z); #2025 moves the sd-admin import into sd-admin and only touches the target_path line of this function.
4. Places this patch will change: copy_pub_key_to_usb() (decode + two checks), tests/test_submission_key.py (new test).
