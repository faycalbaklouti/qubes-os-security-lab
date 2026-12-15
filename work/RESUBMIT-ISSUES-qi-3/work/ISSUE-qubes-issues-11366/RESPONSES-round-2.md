# Responses to council round 2, RESUBMIT-ISSUES-qi-3-11366

Revision after this round: Claude Opus 5.5 (author since the writer gate replaced Claude Fable 5.2). G = openai/gpt-6.3-astra, N = gemini-4-neon. Gemini 4 Carbon timed out (900 s) and has no points here. Body checked again with style-check: 0 FAIL; one WARN (S6 on the one-line Models used line).

## Blocking

- G-B1, "the usage flags tell the two requests apart". Fixed: flags describe what a subkey is for, not the request. Now: "With separate subkeys, the usage flags say whether a subkey is for signing or for encryption." The run selects the same signing subkey in both requests (keygrip EE532C57... in both, run log), and its flags are `s`.
- G-B2, "By default the server asks before every request". Fixed with the exact scope of the code: "By default the server asks before signing and before decrypting", linked to `splitgpg2/__init__.py` L361-L366 at 7de686c, where `autoaccept` defaults to `no` and both `pksign_autoaccept` and `pkdecrypt_autoaccept` fall back to it (`TIMER_NAMES = ('PKSIGN', 'PKDECRYPT')`, L1465-L1468). The untested scope follows in one sentence: "I tested neither that setting nor keys other than RSA."
- G-B3 and N-B1, Claude Opus 5.5 in the review entry. Fixed: its round-1 answer was empty, and in round 2 it was the author. The entry is now "review by GPT 6.3 Astra and Gemini 4 Neon", the two critics whose reviews returned in both rounds.
- N-B2, title entry. Rejected, with evidence: the round-1 note that the title was written "by Gemini 4 Carbon and Claude Opus 5.5" was wrong. The issue has one rename, on 12 Dec 13:56:10 UTC, which only appended ` [sec:mid]` to the original words ("split-gpg2: missing OpenPGP key-usage check allows signing with RSA [S] subkey via PKDECRYPT"). The attribution record ties the original title and body to a Gemini 4 Carbon session. The Claude Opus 5.5 edits of 12 Dec (TR-issues, CL-qi) changed the body, not the title. So "title by Gemini 4 Carbon" is right. The rename events are in CHANGES-since-round-1.md for the next round.

## Non-blocking

- N-NB1 and G-NB7, fold paragraph. Fixed: one sentence stays, the one a reader needs to read the log ("The two tracebacks in the run log are what the server prints when the stand-in denies the signing prompt."). The note on the five settings repeated a `#` line of the log, and the note on `grep -c` explained a shell basic; both are gone.
- N-NB2, step 4 target. Fixed: "The setup script writes `keys-colons.txt` and `sign-subkey.pub` to the home directory of the server. Copy them to the home directory of the client, next to `probe.py`." This is where the run put them (`cat > keys-colons.txt` in the client home).
- N-NB3 and G-NB5, Actual behavior wording. Fixed: "The probe sent two requests for the signing subkey. For the signing request the server asked for confirmation, and the stand-in answered no. For the decryption request the server returned a valid signature without asking:".
- N-NB4 and G-NB6, repeated clause and bare link labels. Fixed: the clause "and split-gpg2 already reads those flags" is gone; the links sit on "doesn't check them", "example configuration" and "asks before signing and before decrypting".
- N-NB5, permalink range and split limits. Fixed: L361-L366; the no-display reason moved into step 2 ("because my test qubes have no display"); the untested scope is one sentence.
- N-NB6 and G-NB1, Brief summary progression. Fixed: sentence 2 now says what the client sends; sentence 3 gives the precondition and that it isn't the default; sentence 4 the tested setting; sentence 5 the result.
- N-NB7, padded digest. Fixed: "It sends a padded message digest over qrexec as data to decrypt with that subkey, and with RSA the decrypted result is a valid signature." The run sends "<283 bytes: the padded digest as RSA ciphertext>".
- G-NB2, a person refusing a real dialog. Fixed: "A stand-in for the prompt denied the signing request".
- G-NB3, "shadows" and the template. Fixed: "installs stand-ins for its prompt programs"; step 1 names `fedora-44-xfce`. Clean-up: "Afterwards, delete the policy file and remove the two qubes." after the steps.
- G-NB4, Expected. No change: "should" and one observable stay; the example-configuration caveat stays in Additional information.
- G-NB8, headings, scope, quotation. No change needed. The S6 WARN on the model line is recorded in the lane note: the disclosure is one line by convention.

## Choice

Both critics chose option A of PLAN.md. A is kept.
