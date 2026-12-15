`core3ext/qvc/__init__.py` raises unhandled `RecursionError`, `ValueError`, and `UnicodeDecodeError` in `qubesd` when a webcam backend writes self-referential `/parent`, a colon-less `/parent`, or non-ASCII bytes under `/formats/*`.

Break parent cycles and skip malformed QubesDB entries cleanly without requiring newer `qubes-core-admin` APIs.

Tested with unit tests (`7` fail pre-fix, pass with fix). Not tested live on `dom0`.

Fixes QubesOS/qubes-issues#11381

Written with AI assistance.
