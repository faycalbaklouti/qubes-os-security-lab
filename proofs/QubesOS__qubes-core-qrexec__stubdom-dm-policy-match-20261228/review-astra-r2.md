# Round 2 shape and break review of W7-2-01 (reviewer: openai/gpt-6.3-astra via OmO category deep; writer: Claude)

Reviewed tree d57f5561f23668c072a34e8bd5f851f435bfbc1c (commits 6e3ab46 fix, c8c97de tests on base e0e9458). Review text saved verbatim from the task result.

## 1. Verdict: `ship`

Tree `d57f5561f23668c072a34e8bd5f851f435bfbc1c`.

The round-one objection is resolved. The matcher and notification changes are justified independently, and the revised tests distinguish their failures. No further changes required for this scope.

## 2. Shape review

1. **Smallest change.** The two matcher expressions and one explanatory comment are sufficient (`qrexec/policy/parser.py:469,481,530`). The notification helper is necessary to avoid an exception on the newly denied calls (`qrexec/tools/qrexec_policy_exec.py:39-42,401-415`). I reproduced that exception independently.
2. **State ownership.** The parser owns matching. The executor owns notification routing, with one helper shared by allow and deny (`qrexec_policy_exec.py:39-42,132-134,402`). Keep the direct lookup in `AgentAskResolution` (`:64-65`). Asking requires a source the confirmation agent can represent, whereas notifying only requires a destination GuiVM (`qrexec_policy_agent.py:254-262,505-506,628-671`). These are different requirements. Sharing the fallback would reintroduce the incomplete behavior from round one.
3. **Existing helpers and fixtures.** Searched `qrexec/` for `guivm`, `stubdomain`, `-dm`, `removesuffix`, and `notify_call`. No existing equivalent notification lookup. The patch preserves `is_dom0()` and literal matching (`parser.py:231-252`), reuses `StringPolicy` and `gen_req` (`tests/policy/parser.py:1652-1666`), and extends the existing notification fixture without changing its default (`tests/tools/qrexec_policy_exec.py:183-199`).
4. **Delete.** Nothing. Keep both notification tests, both deny parameters and the wildcard compatibility rows.
5. **Beyond the bug.** An absent ordinary source now skips deny notification rather than raising. A nonempty entry missing `guivm` no longer benefits from the old allow-side `KeyError` handler (`e0e9458:qrexec/tools/qrexec_policy_exec.py:124-131`; HEAD `:39-42`). Acceptable under the current producer and type contract (`qubes-core-admin/qubes/api/internal.py:148-152`; `qrexec/utils.py:115-125`).

## 3. Break review

Ran Python 3.12.3 in four independent scratch copies, keeping the new tests in every copy:

```text
python3 -m pytest -q -p no:cacheprovider -o 'python_files=*.py' \
  qrexec/tests/policy/parser.py qrexec/tests/tools/qrexec_policy_exec.py \
  --tb=short
```

| Production files | Passed | Failed | Failing cases |
|---|---:|---:|---|
| Base `e0e9458` | 128 | 4 | Matcher, allow notification, both deny parameters |
| HEAD `c8c97de` | 132 | 0 | None |
| HEAD, parser reverted | 131 | 1 | Matcher |
| HEAD, executor reverted | 129 | 3 | Allow notification, both deny parameters |

The failures were:

- `test_002_stubdomain_source`: `AccessDenied not raised` (`tests/policy/parser.py:1665-1666`).
- `test_005_allow_notify_stubdomain`: no notification instead of the expected call (`tests/tools/qrexec_policy_exec.py:292-294`).
- `test_023_deny_stubdomain`, both parameters: `KeyError: 'source-dm'` and `KeyError: 'gone-dm'` (`tests/tools/qrexec_policy_exec.py:441-453`; base `tools/qrexec_policy_exec.py:399`).

**Independent no-match verification.** I also ran the real `StringPolicy` evaluator through `handle_request()` with the notification socket mocked, rather than using `MockPolicy.evaluate()`. Both copies raised `AccessDenied("no matching rule found")` internally with `notify=True`, as specified by `parser.py:1877-1883` and `exc.py:33-35`.

| Source | Matcher change alone | HEAD |
|---|---|---|
| `source-dm` | `KeyError` at executor line 399 | `result=deny`, one `policy.Notify` to `gui`, original source preserved |
| `gone-dm` | `KeyError` at executor line 399 | `result=deny`, no notification |

The new deny test catches the executor regression. Its fixture supplies the denial explicitly (`tests/tools/qrexec_policy_exec.py:57-59,83-84`), so it does not independently establish the parser's default notification flag. The separate probe establishes that connection.

No junk tests. The four new collected cases demonstrably fail without their corresponding production changes. The two wildcard table rows are compatibility assertions, not expected red-on-base regressions (`tests/policy/parser.py:603-604`).

## 4. Maintainer objections

None blocking. The production commit explains why matching and notification routing belong together. The tests remain in a separate commit and follow the existing fixture organization. Neither commit claims working stubdomain confirmation dialogs.

`git diff --check e0e9458..HEAD` passed. I verified the tree ID again after testing. I did not run GTK, socket tests, linters, or live Qubes tests. All experiments ran in scratch copies; the original checkout was untouched.
