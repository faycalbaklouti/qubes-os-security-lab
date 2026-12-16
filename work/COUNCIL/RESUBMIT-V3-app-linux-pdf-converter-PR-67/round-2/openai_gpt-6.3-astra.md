BLOCKING:
- `qubespdfconverter/tests/test_client.py:358-359` | `TC_Archive` adds a class for one test without a fixture. The existing [TC_ClientCancel](https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/tests/test_client.py#L217-L262) already tests unrelated `Job` methods using temporary directories. C4.3 requires reuse where possible. | Delete the class declaration and preceding extra blank line. Keep the regression method in the existing class.

NON-BLOCKING:
- `qubespdfconverter/client.py:805` | The smallest fix is to use `shutil.move()` in `Job._archive()` so archiving succeeds across filesystems. The production diff makes only that substitution.
- `qubespdfconverter/client.py:802-805` | `Job._archive()` owns the archive destination and move. `_start()` schedules it once at lines 746-750. The existing `shutil.move()` at lines 730-735 handles the trusted output separately. No duplicated computation, filtering or scheduling.
- Repository reuse | Searched `_archive`, `shutil.move`, `rename`, `EXDEV`, `QubesUntrustedPDFs` and `TemporaryDirectory` across the package and tests. The [existing output move](https://github.com/QubesOS/qubes-app-linux-pdf-converter/blob/7ea66b6b668d1005ca8bac66e4110803795a97ef/qubespdfconverter/client.py#L730-L735) supplies the idiom. No archive-specific helper or EXDEV fixture exists on the base.
- `qubespdfconverter/tests/test_client.py:360-372` | Keep both assertions. They verify removal of the source and preservation of its contents, rather than exercising a guard. The recorded run passes all 96 tests and fails the new test when the fix is reverted.
- `qubespdfconverter/client.py:805` | `shutil.move()` also falls back on rename errors other than EXDEV and treats an existing destination directory as a container. A same-named directory can therefore receive the original inside it instead of causing an error. No operators, CLI defaults, `--in-place` handling or existing tests change. ([docs.python.org](https://docs.python.org/3.12/library/shutil.html?utm_source=openai))

CHOICE: n/a

VERDICT: shrink
