# Desktop #81: partial independent check

The report and the test log reverse F1 and F2. This note uses the report's
numbers. The serializer returned a complete tar, but the measured Python
allocations did not show two simultaneous archive-sized buffers.

## Which item is which

The first column refers to `AUDIT-DLC-81-NEON/FINDINGS.md`. The second refers
to `AUDIT-DLC-81-NEON/logs/verify_pr81_findings.log`. The lines identify the
subjects of the tests, not independent confirmation of their assertions.

| Report | Recorded tests | Definition in desktop `496945d1ce` |
| --- | --- | --- |
| F1, line 25 | `test_F2a` through `test_F2c`, lines 8–10 | `qubesappmenusext/__init__.py`: `update_pending()` 314–329, `on_feature_set_menu_update_pending()` 332–338 |
| F2, line 50 | `test_F1a` through `test_F1c`, lines 5–7 | `qubesappmenus/__init__.py`: `templates_archive()` 903–925, `templates_allowed()` 928–942 |
| F6, line 108 | `test_F6b`, line 15 | `qubesappmenusext/__init__.py`: `prepare_store()` 71–93 |

The F1 constant `PROHIBITED_FEATURES` is defined in the separate
`qubes-core-admin` checkout at `f4313e562f`, `qubes/ext/admin.py:30`.
F6b is a test label within F6, not a separate report heading.

## F2 memory claim only: refuted for the measured runs

`templates_archive()` creates a `BytesIO` at line 907 and returns
`data.getvalue()` at line 925. A complete archive in memory is confirmed.
The claim that this necessarily costs two full Python buffers is not.

| Input | Tar bytes | Peak traced bytes | Peak with deliberate copy |
| ---: | ---: | ---: | ---: |
| 256 KiB | 266,240 | 320,862 | 535,772 |
| 1 MiB | 1,054,720 | 1,193,836 | 2,112,708 |
| 4 MiB | 4,198,400 | 4,652,326 | 8,400,036 |

The check used the function and its two supporting definitions from the
pinned Git blob, not a reimplementation. Each run used one regular file
with a fixed timestamp. The check verified the returned member's name and
size. After recording the serializer's peak, it reset the peak counter and
held a distinct, equal copy of the result. Only that control reached twice
the tar length in all three cases.

This is a CPython 3.12.3 `tracemalloc` result, not an RSS measurement or
a live Qubes test. KSM was on. The measurement excludes input preparation,
RPC transport and downstream consumers. It does not bound allocator
internals, other interpreters or workloads with many members. The evidence
supports correcting the memory description, not a code change for a
presumed second copy.

## Unassessed

F1 ownership and feature validation, F2 policy scope and timing, and F6b
migration and extraction remain unassessed. No cross-domain or special-file
tests ran. I did not search the rest of the diff for vulnerabilities.
No security verdict or fix follows from the numbering or memory check.

The local desktop objects match `992d022cd3` and `496945d1ce`. Cached
`inputs/pr534.json` identifies client `02e525b17b`, but the shallow client
clone is at `eef200fd55` and lacks the requested object. I did not substitute
that checkout for the PR head. See `checks.log` for the full IDs, commands
and measurements.
