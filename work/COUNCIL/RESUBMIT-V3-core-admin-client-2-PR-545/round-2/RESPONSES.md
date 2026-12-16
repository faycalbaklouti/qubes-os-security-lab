# Responses, round 2 (patch), PR 545 (RESULT: blocking)

BLOCKING
1. test_032 doesn't pin the terminate condition. Accepted, fixed in the test: test_032 now builds the worker's state directly with a real child that already exited 0 (subprocess.Popen(['true']), waited), calls cleanup_tar2(terminate=True) and asserts extract_failed. No mock; deterministic. The arm with "terminate or" removed is recorded (it must fail only test_032). The unexpected-chunk case is dropped from the tests: it can't be made deterministic in the worker, and the terminate condition it relied on is now tested directly.

NON-BLOCKING
- Keep the flag, cleanup branch, import status, reset. Accepted, kept.
- First commit's claim. Accepted: "The extraction worker logs a tar error (...) and goes on with the next archive, but at the end it exits 0. An import process can also fail after extraction succeeds." _handle_volume_data() stays unchanged; swallowed volume-import errors are a separate tracker item (C3.8 c).
- Effect first. Accepted: the body now opens "The restore reports success even though a restored qube may be incomplete."
- "cat, which exits 0 when the import fails". Accepted: "For an uncompressed dom0 home, "cat" can exit 0 even if the import fails."
- "Forget the joined import process". Accepted: "Clear the import process after joining it, so its status doesn't affect the next archive."
- Test subject. Accepted: "tests: check the worker's exit code after extraction fails".
- Duplicate of _save_qubes_xml(). Accepted: the tests use functools.partial(BackupRestore._save_qubes_xml, path); the helper is gone.
- Prefix, old-tests WARN. Agreed: backup/restore: is used by 31cea81 on this file; the removed line extends an import.
Diff after this round: restore.py 10+/1- (unchanged), tests 67+/1-.
