1. Format the generated policy line before opening `60-registered-arguments.policy` in `qubes-rpc-dom0/policy.RegisterArgument` and reject the registration via `die()` when `Rule.from_line()` raises `PolicySyntaxError`. Yes: the diff makes only that change in `qubes-rpc-dom0/policy.RegisterArgument` (lines 60-61 and 138-147; 6 net lines added) plus a two-caller test helper and two tests in `qrexec/tests/policy/admin.py` (lines 22-26 and 288-332).

2. `main()` in `qubes-rpc-dom0/policy.RegisterArgument` (line 91) owns writing to `POLICY_FILE`, and `Rule.from_line()` in `qrexec/policy/parser.py:1488` owns single-line policy syntax validation. Every place in the diff that computes or filters the rule line:
- `qubes-rpc-dom0/policy.RegisterArgument:138-142` formats `rule` once from `POLICY_RULE` (moved ahead of `open()`).
- `qubes-rpc-dom0/policy.RegisterArgument:144` validates that formatted line once via `Rule.from_line(policy, rule, filepath=POLICY_FILE, lineno=None)`.
No duplicate regex, character list, or secondary validator is added (the pre-existing raw-bytes `VALID_CHARS` check at line 71 runs before ASCII decoding and is untouched).

3. Searched `wt-main` with `git grep` across `qrexec/` and `qubes-rpc-dom0/` for `RegisterArgument`, `60-registered-arguments`, `Rule.from_line`, `from_line`, `ValidateParser`, `validate_service`, `get_invalid_characters`, `sanitize_service_name`, `qubes-rpc-dom0`, `SourceFileLoader`, `POLICY_FILE`, `POLICYPATH`, `RUNTIME_POLICY_PATH`, `policy_dir`, `PolicySyntaxError`, `load_policy_file`, `POLICY_RULE`, `def _lock`, and `fixture`. Existing pieces found and reused:
- `Rule.from_line()` (`qrexec/policy/parser.py:1488`) and `PolicySyntaxError` (`qrexec/exc.py:39`), reused at `qubes-rpc-dom0/policy.RegisterArgument:60-61,144-145`. (`validate_service_and_argument()` at `qrexec/policy/parser.py:136` is called inside `Rule.from_line()`, and calling it alone would miss an empty service name; `ValidateParser` at `qrexec/policy/parser.py:2134` asserts a single policy directory at line 2154 and re-parses the whole directory.)
- `die()`, `POLICY_FILE`, `POLICY_RULE`, and the already-loaded `FilePolicy()` instance in `qubes-rpc-dom0/policy.RegisterArgument:64-65,73,133`.
- The `policy_dir` fixture (`qrexec/tests/policy/admin.py:44`) and pytest's built-in `tmp_path`, reused by both added tests (`:322,329`) without adding a new fixture or test file (and without needing an `rpm_spec/qubes-qrexec.spec.in` `%files` update). No existing test helper loads `qubes-rpc-dom0/` scripts.

4. None to delete. Both hunks in `qubes-rpc-dom0/policy.RegisterArgument` (`:60-61`, `:138-147`) are needed to check the line before opening `POLICY_FILE` and exit via `die()` on syntax error. In `qrexec/tests/policy/admin.py`, `register_argument` (`:288-319`) is shared by two behaviour tests: `test_register_argument` (`:322-326`) covers the normal write path (previously untested), and `test_register_argument_invalid_service` (`:329-332`) covers the reported bug (fails on `af105736` by writing the broken line, passes on tree `2631d00ee7a104137adf75b0e9e1c4bc50460086`). Neither test exercises a synthetic guard or private state.

5. Nothing changes beyond the bug. File creation mode, `_lock()`, `FilePolicy()` loading both `RUNTIME_POLICY_PATH` and `POLICYPATH`, duplicate-registration handling, logging on valid calls, untouched formatting in `qubes-rpc-dom0/policy.RegisterArgument`, and all existing tests in `qrexec/tests/policy/admin.py` remain unchanged. Invalid generated lines now fail via `die()` before `POLICY_FILE` is opened or created.

BLOCKING: none

NON-BLOCKING:
- `qrexec/tests/policy/admin.py:264` still has a pre-existing inline `mock` import inside `test_api_get_files` that is now shadowed by the top-level import added at line 26 | leave untouched to avoid modifying an unrelated test, or remove that local import if cleaning up the file.

CHOICE: n/a

VERDICT: ship
