# Responses, shape round RESUBMIT-V3-core-admin-client-PR-546 round 1

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (openai/gpt-6.3-astra), removal-only shape review of the exact series that ships: b81ae05 and 539765f on main e0746d6, tree d3341bcf38f82820eb67777a83865f92e9948d75. Verdict: ship. BLOCKING: none.

1. Smallest fix: the diff refuses extracted symlinks, and walks that can't list a directory, before truncation or import. It does this once. Nothing to remove.
2. Owner and duplicates: `extract_rpm()` owns the extracted tree. The walk records listing errors, checks each entry and refuses an incomplete walk, with no duplicate validation elsewhere. Nothing to remove.
3. Existing helpers searched (`walk`, `lstat`, `S_ISDIR`, `S_ISREG`, `islink`, path validators): none does this. The check in `qvm_template_postprocess.py:95` serves the installer-created RPM link and has another purpose. The test reuses `QubesTestCase` and the adjacent extraction fixtures.
4. Hunks and tests to delete: none. All three test cases check acceptance and whether `truncate` runs.
5. Changes beyond the bug: the allow-list also refuses special files and directories that can't be listed, which matches the package format. The installer-created `template.rpm` link still works. No option, default or existing test changes.

No change after this round. The tree that ships is d3341bcf38f82820eb67777a83865f92e9948d75. `style-check --kind shape`: 0 failures, 0 warnings.
