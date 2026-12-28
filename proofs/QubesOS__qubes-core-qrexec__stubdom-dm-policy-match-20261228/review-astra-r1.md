# Round 1 shape and break review of W7-2-01 (reviewer: openai/gpt-6.3-astra via OmO category deep; writer: Claude)

Reviewed tree 715c030ef13918f70fcecf17ea91f4906e86d580 (commits 00c9919 fix, 48f5cbf tests on base e0e9458). Review text saved verbatim from the task result.

## 1. Verdict: `shrink`

Tree `715c030ef13918f70fcecf17ea91f4906e86d580`.

The matcher change and deny/allow notification handling are appropriately small. The ask change is incomplete: its test passes with a mocked agent, but the real confirmation dialog cannot display the stubdomain source. Narrow the patch rather than claiming working ask support.

## 2. Shape review

1. **Smallest change:** The two matcher return expressions and explanatory comment are sufficient for the matching change (`qrexec/policy/parser.py:469,481,530`). The shared GuiVM lookup is justified for notifications (`qrexec/tools/qrexec_policy_exec.py:39-42,132-134,402`).
2. **State ownership:** Matching belongs to `WildcardVM` and `AnyVM`. GuiVM selection belongs to the executor. The two suffix predicates are short enough that extracting a separate helper would not improve this diff.
3. **Reuse:** Searched for `-dm`, `stubdom`, `guivm`, `removesuffix`, `removeprefix`, and `.match(` throughout `qrexec/`. No existing stubdomain helper. Existing `match_strings()` and `is_dom0()` already own literal and administrative identity matching (`parser.py:231-252`). The tests reuse `StringPolicy`, `gen_req`, `MockPolicy`, and `notify_call` appropriately.
4. **Delete:** Remove the incomplete ask behavior and its corresponding test from this narrowly scoped change, or resolve the real-agent incompatibility before retaining them (`qrexec_policy_exec.py:65`; `tests/tools/qrexec_policy_exec.py:456-463`). Keep the other tests.
5. **Beyond the bug:** Missing ordinary sources now take the no-GuiVM path instead of raising during deny or ask. That is reasonable. Missing `guivm` fields behave differently on allow; see below.

## 3. Break review

**a-b. Matcher inputs and compatibility.** The production token matcher calls are `parser.py:1601-1605,1627-1629`. Sources are strings; verified targets are `VMToken` subclasses of `str` (`parser.py:255,1011-1040,1049-1067`). The direct test caller also passes verified tokens (`tests/policy/parser.py:652-658`). Other `.match()` calls are regex operations.

No valid UUID, `@adminvm`, `@default`, `@dispvm`, or valid disposable-template name conflicts with the suffix check. Core-admin reserves `-dm` (`qubes/vm/__init__.py:96-97`). Literal equality remains unchanged (`parser.py:231-244,358-370`). The USB proxy constructs an exact-name allow rule (`qubesusbproxy/core3ext.py:497-510,695-712`).

**c. Consumer compatibility.** The real ask path is the objection:

- The executor builds icons from system-info domains but sends the original source name (`qrexec_policy_exec.py:77-107`). The agent builds its entries from those icons and requires an entry for the source (`qrexec_policy_agent.py:87-106,254-262,505-506,592-610`). Consequently the stubdomain prompt cannot open.
- Ask without a forced target also depends on source metadata during target collection (`parser.py:1313-1322,1896-1902`). The new test bypasses collection through `MockPolicy.evaluate()` (`tests/tools/qrexec_policy_exec.py:61-72`).

Neither ask case is needed by the supplied GetDate or USB rules (`qubes-rpc-policy/qubes.GetDate.policy:6-7`; `core3ext.py:505-510`). Treat broader ask support separately. I did not conduct an additional policy-bypass search.

**d. Non-stubdomain behavior.** The former allow-side `except KeyError` covered both missing domain and missing field (`e0e9458:qrexec/tools/qrexec_policy_exec.py:124-131`). The helper now handles the former but not the latter (`qrexec_policy_exec.py:41-42`). Current core-admin always supplies `guivm`, including `None` (`qubes/api/internal.py:148-152`), consistent with `qrexec/utils.py:115-125`. This is not a blocker for that producer.

**e. Tests actually run.** Python 3.12.3, three independent scratch copies:

```text
python3 -m pytest -q -p no:cacheprovider -o 'python_files=*.py' \
  qrexec/tests/policy/parser.py qrexec/tests/tools/qrexec_policy_exec.py \
  --tb=short
```

| Tree | Result |
|---|---:|
| Base production with HEAD tests | 5 failed, 128 passed |
| Production commit `00c9919` | 128 passed |
| HEAD `48f5cbf` | 133 passed |

All five added cases failed against base. The parser and notification assertions exercise actual behavior (`tests/policy/parser.py:1652-1666`; `tests/tools/qrexec_policy_exec.py:430-453`). The ask test verifies dispatch, not usable confirmation. The two added matcher-table rows are legitimate compatibility checks (`tests/policy/parser.py:603-604`).

**f. Python compatibility.** `removesuffix` is reasonable. The GUI agent already uses Python 3.9's `importlib.resources.files()` (`qrexec_policy_agent.py:353-355`). Neither the RPM nor Debian metadata explicitly establishes a 3.9 minimum (`rpm_spec/qubes-qrexec-dom0.spec.in:43-44`; `debian/control:64-68`). I would not introduce a compatibility shim.

## 4. Maintainer objections

Both commit subjects follow repository conventions, and production and tests are cleanly separated. The production message explains the cause and USB compatibility. No commit-message objection.

`git diff --check e0e9458..HEAD` was clean. I did not run GTK, socket tests, linters, or live Qubes tests. The GUI finding is from source inspection, not a live reproduction. No changes were made to the original checkout.
