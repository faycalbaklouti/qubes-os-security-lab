BLOCKING: none

NON-BLOCKING:
- Smallest fix | Reject text over 256,000 UTF-8 bytes before writing, then replace stale image data and metadata under the existing clipboard lock. The diff does only that, including recording an empty copy as cleared.
- State ownership | `qubesmanager/clipboard.py:66-74` owns encoding and rejection. Lines 97-108 write the same bytes, clear the image, record the timestamp, size and cleared state, then publish the source. Lines 68 and 105 both read the encoded length; neither repeats the encoding or filtering. No duplicate scheduling.
- Existing helpers | I searched `qubesmanager/` for clipboard writers, metadata helpers, `256000`, lock paths and fixtures. Both `clipboard.py:63` and `log_dialog.py:72` already call the shared writer. `clipboard.py:120` formats an existing file's size; `utils.py:555` handles Qt teardown; `settings.py:1882-1885` concerns qube notes. None replaces this logic. `tests/conftest.py:26` supplies a mock Qubes application, not clipboard files.
- Deletions | Keep all production hunks and both package lists. `qubesmanager/tests/test_clipboard.py:38-66` checks the files and the daemon's line-oriented format, lines 69-83 check acceptance, refusal and preservation of previous contents, and lines 86-93 check empty-copy metadata. None tests only a guard.
- Scope | The new `>` comparison accepts exactly 256,000 bytes. Oversized copies now warn without replacing the clipboard. Empty copies still write zero bytes. No existing operator, default, function signature or test changes.
- `final.patch:72-73` | Delete “so that a failed write leaves the previous owner in it.” Writing `.source` last preserves the previous owner if an earlier operation fails, but opening `.source` with `"w"` at `clipboard.py:107` truncates it before its own write succeeds.
- Verification | The candidate log for tree `88d847664607b471920300ddf44e0315f9fc0f20` records 427 passed, one skipped, pylint 10/10 and a passing screenshot job. The adjusted base and reverted writer each record four failures and one pass. The third live run records image, log text, then image again after reverting, and refusal of 300,000 bytes with the clipboard unchanged. These are recorded results, not tests I reran.

CHOICE: n/a

VERDICT: ship
