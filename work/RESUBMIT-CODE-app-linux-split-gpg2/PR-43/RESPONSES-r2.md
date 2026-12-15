# Round 2 (patch, commit `866c92cd`) responses, QubesOS/qubes-app-linux-split-gpg2#43

Author: Claude Opus 5.5. `git diff --shortstat main...` before this round's changes: `3 files changed, 82 insertions(+), 1 deletion(-)` (`866c92cd`); after: `3 files changed, 93 insertions(+), 1 deletion(-)` (`13b6c335`, tree `cebb9a7e`). The growth is the RESET line and the test lines for it and for a clean end of the inquiry in `test_016`, all asked for below.

## ai-gateway/gemini/gemini-4-carbon

Timed out after 900 s with an empty answer: counts as not done (council skill). Round 3 runs on the revised commit.

## ai-gateway/gemini/gemini-4-neon

### BLOCKING

1. `test_016` hangs up during the inquiry and pins `S INQUIRE_MAXLEN 4096`. Fixed in the test. It now skips `S ` status lines as `test_013_genkey_bad_algorithm` does, asserts `INQUIRE CIPHERTEXT`, ends the inquiry with `END` and reads the agent's answer before it closes the connection. Measured with GnuPG 2.4.4: the agent answers `ERR 16777281 Invalid object <gcrypt>` for the empty ciphertext, so the test asserts only that an `ERR` line comes back (`work/measure-244.log`). With `r` removed from the allowed letters the test fails at the inquiry line: `b'ERR 67108989 Wrong key usage\n' != b'INQUIRE CIPHERTEXT\n'` (`work/t1516-no-r.log`).
2. Stale capabilities after RESET. Fixed in the owner: `command_RESET()` sets `key_capabilities` to `None` after forwarding RESET, and the attribute's comment now says `None` means no key or an unknown one is selected. I had rejected the same point in round 1 (no security effect, because the agent holds no key after RESET); with a second family blocking on it, the C3.3 argument decides: without the line, RESET followed by PKDECRYPT or PKSIGN with no key could answer `Wrong key usage` where `main` prompts and then returns the agent's error. `test_015_key_usage` ends with `RESET` and `PKSIGN`, which must get gpg-agent's `ERR 67108881 No secret key <GPG Agent>` (measured on GnuPG 2.4.4 and 2.2.40), and asserts exactly one prompt request (`PKSIGN`). Without the line the test fails: `b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'` (`work/t1516-no-reset.log`).

### NON-BLOCKING

1. Mixed `str`/`bytes` arguments and uncaptured output in the renc probe. Fixed: all `bytes`, `subprocess.run(..., capture_output=True, check=False)`.
2. Check PKSIGN with the renc subkey; send a command after the PKSIGN refusal. The second is done (the `RESET` after the refusal must answer `OK` on the same connection). The first is not added: PKSIGN with a key whose letters lack `s`, `c` and `a` is already tested with the `[E]` subkey in `test_015`, and an `r` key takes the same path.
3. Config note wording ("may ... may"). Fixed: "an RSA key that is allowed to both sign and encrypt".
4. to 8. Commit message. Rewritten: the attacker is "a client qube"; one tense; the first sentence names no identifier; `r` is explained in words ("the letters for encryption and for restricted encryption (used by ADSKs)"); RESET is mentioned; the colon sentence is split; the last paragraph names RSA keys that may both sign and encrypt. `style-check --kind commit-msg`: 0 failures, 0 warnings.

CHOICE: C with RESET clearing the capabilities, as now implemented.
