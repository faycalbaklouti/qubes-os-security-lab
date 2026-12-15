BLOCKING: none

NON-BLOCKING:
- `tests/test_submission_key.py` (`test_refuses_usb_path_outside_printable_ascii`) checks only that `SubmissionKeyException` is raised, without distinguishing the ASCII-decode branch from the control-character branch; contrary to `RESPONSES.md`, changing `decode("ascii")` to `decode("utf-8")` while keeping the printable-ASCII range check still passes the `non-ascii` case through the wrong branch because `ord("É") > 0x7E`, and this repository's own tests (`tests/test_securedrop_manage.py` and `tests/test_config_types.py`) routinely pass a short `match` pattern to `pytest.raises` for multi-branch exceptions | Parametrize a short expected-reason substring per case and pass it via the `match` argument to `pytest.raises` so each input must trigger its own validation branch without pinning full prose.
- Commit message paragraph 1, sentence 1 opens with an eight-word subject (`"Exporting the submission key to a USB drive"`), violating D0 S2 (subjects of eight or more words) | Shorten the opening subject to fewer than eight words and place the USB destination detail after the verb.
- Commit message paragraph 2, sentence 2 (`"Decoding it with errors=\"ignore\" turns a drive labeled \"CLÉ\" into \"/run/media/user/CL\", so the key goes to a new folder in vault instead of the drive, and the export still reports success."`) chains three clauses with `"so"` and `"and"`, crowding multiple propositions into one sentence (D0 S6) | Split off the final clause so the misleading success report stands as its own short sentence.

CHOICE: n/a

VERDICT: ready
