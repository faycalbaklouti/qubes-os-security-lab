# PLAN: QubesOS/qubes-app-yubikey#25, bring to the 15 Dec standard

## Problem

When the YubiKey secret file is still the shipped comment-only file or isn't valid hex, `yk-auth` grants the login with no YubiKey: openssl prints nothing, `ykchalresp` prints nothing without a key, and the two empty strings compare equal. With an invalid NitroKey3 secret the expected OTP is `00000000`, so the USB qube only has to print that.

## Code: options

A. Keep the open PR's commit as is: one guard per branch right after the expected value is computed (`[ -n "$correct_response" ] || exit 1`, `[ "${#hmac}" -eq 64 ] || exit 1`), 4 added lines, shellcheck clean. Written by Claude Opus 5.5.
B. One guard at a shared point. The two branches end separately, each with its own `test`/`exit`, and they check different values, so a shared guard means restructuring the script. That is more lines and more risk in an auth path.
C. Validate the key text when it is read (a hex regex on `key`, base32 on `nk_secret`). That copies a job openssl and base32 already do, adds format rules the script never had (the `AA BB CC` form is accepted today), and misses other ways the HMAC can come out empty.

Maintainers' preference: A. The guide (qubes-app-yubikey.md section 8) says "an empty response, an empty hash or an unreadable config must never lead to `exit 0`". marmarek's review on #22 asked for shellcheck-clean code of about 80 columns, and the guide's C3.1 asks for the smallest diff. A meets all three. No commit split: the repository has no tests or fixtures (guide: "Test: none; by hand in dom0"). Commit message unchanged: it is already signed, and rewording would force a push for no reader gain.

## Text: options

T1. New body in the shape of marmarek's #24: what breaks and when (unfinished or mistyped key file), cause in one sentence, the change in behaviour terms, and one limitation sentence (a set `login-pass` password is still required, so the bypass removes only the second factor). Then a bold "Testing and verification" fold of three to five sentences: real Qubes OS 4.3.2 hardware, shipped 1.3.1 against an RPM built from the branch, `pamtester` on a test PAM service that includes `yubikey`, token stand-ins in a throwaway USB qube instead of a real YubiKey or NitroKey, lightdm and the screen locker not tested, and the proof link. One plain fold with the decisive lines: the `echo -n anything | /usr/bin/yk-auth` command and its `exit status 0` before, `exit status 1` after. Then the disclosure sentence.
T2. Keep today's body (visible reproducer, a 7-row table, three long trace folds and the stand-in script). This breaks the 15 Dec rules: testing text is visible and the folds hold full logs.
T3. Reuse the commit message as the body. It names `sys-usb` and variables in its first sentence (D2.1: sentence 1 names no file or variable) and has no testing fold.

Choice: T1. Maintainer bodies here are short (guide section 6: other humans median 45 words). The visible part stays at about that size, and the table and stand-in script stay on the proof page, which already shows every case.

Title unchanged: `yk-auth: refuse login when the key cannot be used [bug:mid]` (the commit subject plus the tag). Kind stays `bug`: only dom0 can write the key file, so no attacker can bring about the precondition (D4.1). No `Fixes` line: no issue was filed.

Disclosure, last line: one sentence saying that AI models found the bug, wrote the patch and the description, and ran the end-to-end tests on real Qubes OS 4.3.2 hardware with software stand-ins for the tokens, and that nothing was tested with a physical YubiKey or NitroKey.

## Decision (after round 1)

Round 1 (GPT 6.3 Astra, 5 blocking points, all answered in round-1/RESPONSES.md). Code: option A, unchanged. The `alternate_response` point was rejected: it comes from the same key through the same openssl call, so it is empty exactly when `correct_response` is. The proof's patch gives the same tree as the PR head (3e48ad9f). Text: T1 with these changes. The NitroKey3 cause is described as "no HMAC can be computed". The bold Testing fold states both paths and the normal-use checks, then separate before and after folds with the decisive rows and the CLI line, and shellcheck from the proof page. The untested old `yk-` config names are named. The stand-ins move from the disclosure into the fold. Kind stays bug:mid; the missing ground is that no one outside dom0 can bring about the unusable key file.
