BLOCKING: none

NON-BLOCKING:
- Smallest fix | Exit with status 1 after the existing unsupported-port diagnostic. `sender/webcam.py:42` does only that, as intended by [4dcf565](https://github.com/QubesOS/qubes-video-companion/commit/4dcf565).
- State ownership | `Webcam.__init__` owns port selection. `sender/webcam.py:39` checks the port, `:42` rejects it and `:43` assigns the accepted value. No duplicate check is added.
- Reuse | Searched the supplied constructor, service wrappers and fixture guidance. `sender/webcam.py:52,59,65` already use `sys.exit(1)` for invalid arguments. `qvc.Webcam:9` forwards the argument; `qvc.WebcamDetach:5-8` validates a separate request. No shared rejection helper is needed.
- Deletions | None. Removing the only insertion restores the bug. No branches or tests were added, so there are no guard-only tests to remove.
- Scope | No operators, defaults or existing tests change. Unsupported ports now fail before resolution parsing or streaming. Supported ports and resolution-only requests retain their existing paths. The supplied context describes the live test cases but omits their final results.
- Reviewed tree | `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`. No code changes requested.

CHOICE: n/a

VERDICT: ship
