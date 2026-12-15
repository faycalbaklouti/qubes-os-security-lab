# Round 4 (prose): answers to every point

Author: anthropic/claude-opus-5-5 (resumed session of 15 Dec, 13:10 UTC; PI_MODEL claude-opus-5-5). Result of the round: blocking, 7 blocking points from 2 valid critiques (GPT 6.3 Astra 3, Gemini 4 Neon 4). Gemini 4 Carbon timed out after 900 s without an answer, so its review counts as not done.

Size: round-4 input 38 files, 5,042 lines; after the changes 38 files, 5,043 lines. The one added line is the reference-link definition for the source link of the #8847 row.

Base: the tracker moved from `da82577` to `111b0fc` (9 commits, none touching a path of this patch). The clone was reset to `111b0fc` and the 38 files were restored byte for byte (SHA-256 checked), so the patch now applies to `111b0fc`.

Where this round reverses an earlier one: round 3 had changed "the four services of the proxy" to "the proxy's four services" on the Opus critic's advice. Gemini 4 Neon now points out that W12 forbids `'s` on a program. W12 names programs explicitly, so the `of` form is back in both places.

## openai/gpt-6.3-astra

Blocking

1. Bug count on the notes page. Accepted (same as Gemini point 2). Row 2 holds four bugs and row 1b two symptoms, so "seven low-priority bugs" was wrong. The count is gone: "The audit found low-priority bugs and one design note. The table below lists them in eight rows, under the four findings of the first pass."
2. "Two passes showed both" on the PIN page. Accepted. Checked against the logs: both passes sent the empty request to all four services, all with `rc=1` (first pass `test5_malformed_oversized_twotokens.log` lines 7 to 10, second pass `03_finding01_live.log` lines 62 to 65), and both measured the size only on `ctap.GetInfo`. The lead now says: "Both passes of the audit showed the PIN part and the empty request on Qubes OS 4.3.2 with `qubes-ctap` 2.0.8 and a software key, on 14 December 2026. They measured the request size on the info service only." Row 1b of the notes page says the same: "Live, both: the size on the info service, the empty request on all four. Source for the rest."
3. Two-key step 3. Accepted. Step 1 writes the key logs in the USB qube, and qrexec v4.3.15 writes `/etc/qubes/policy.d/60-registered-arguments.policy` in dom0 (`POLICY_FILE` in `qubes-rpc-dom0/policy.RegisterArgument`). Step 3 now reads: "Read both key logs in the USB qube, and `/etc/qubes/policy.d/60-registered-arguments.policy` in dom0."

Non-blocking

- "No claim of the first pass was wrong as a whole". Accepted: it contradicted the "seven of fourteen" correction. The verifier's `verdicts.json` has one downgraded and three confirmed findings, none refuted. New text: "No finding was refuted. The corrections above narrow claims, lower ratings, and fix wrong statements."
- "repeated the checks of the first". Accepted: "The second pass repeated most checks of the first with its own scripts."
- "no user has reported it". Accepted on the PIN and two-key pages: "the audit found no user report of it", with the dated title search kept above it. On the proxy-errors page the claim was also wrong in substance: the register request without `rp.name`, one trigger of case 2, is reported in QubesOS/qubes-issues#11162. That page now names #11162 and gives the reason the bugs stay in the tracker: they were found by code analysis, and the project lead asked that user-reported problems come first.
- 5d-iii conflates the answer with its cause. Accepted. The log line is `TWO_CRED_ALLOW_LIST -> rcmd=0x83 status=0x2e len=1` with the script's own comment that the proxy stopped at the first credential, and no per-key trace shows that. New text: "The proxy still returned "no credentials" (`0x2e`)."
- "So have the deny rules that #44 makes possible". Accepted (same as Gemini non-blocking 1): "Deny rules for single PIN commands, which #44 makes possible, are listed as errors in the same way." The run in `global-config-check.txt` (lines 52 to 63) lists those rules, with source `@anyvm`, as errors.
- "That no cancel is sent is read from the source". Accepted on both pages: "The source shows that the service sends no cancel." on the two-key page, and "The source shows that no cancel is sent." in the corrections table.
- "Unit tests of two test changes", "The second pass points out a trap". Accepted: "Unit tests of two experimental patches." The trap sentence is gone, and the paragraph now opens: "Read from the source: the service waits for the keys in rounds of five seconds, and keeps waiting after a round without an answer."
- "which every other proof of the audit uses". Accepted: "The three other proofs of the proxy use them."
- Order of the notes page, classification, evidence tiers, the two-column table, short excerpts and disclosure lines. Kept, as the critic advises.
- CHOICE 1A, 2B, 4C. Same as the decision in the plan.

## ai-gateway/gemini/gemini-4-neon

Blocking

1. #9001 row, unclear pronoun. Accepted. `qctap_proxy.py` at `c3e581b` has the `--hid-bus` option (line 255), and `uhid.py` sets the default bus to `BUS.BLUETOOTH`. The log shows `fido2-token -L: []` with the default bus, and the proxy listed after the client proxy was started with `--hid-bus USB`. New text: "With the default bus, `fido2-token -L` listed no device. With the client proxy started with `--hid-bus USB`, `fido2-token -L` listed the proxy."
2. Bug count. Accepted, as GPT point 1.
3. Opening sentence of the proxy-errors page. Accepted. New text: "Four small bugs in the CTAP proxy 2.0.8 break requests from a qube that may use the key. The client gets no answer, the proxy refuses a valid request, or the info answer lists PIN support that the qube may not use." Each clause now names its actor, and case 1 is covered.
4. "a key with a PIN refuses a registration that comes without it". Accepted. `three_arm_part2c_and_f2.log` line 65 has `u2f_register_ok` on the key with `"pin_set": true`, so only the CTAP2 registration was refused. The Global Config page and the notes page now say: "In the test, a key with a PIN refused a CTAP2 registration that came without the PIN". The PIN page already said CTAP2 in its advice; its step table now says "registers a CTAP2 credential without the PIN" as well.

Non-blocking

- "So have the deny rules" (W7, T2). Accepted, as GPT.
- KSM sentence points "below". Accepted: "KSM was off, which matters for the memory figure of the request size proof and the timing of the two-key proof", with both links.
- "every other proof". Accepted, as GPT.
- W12 "the proxy's four services". Accepted in both places: "the four services of the proxy". See the note on round 3 above.
- Case 2 with the kept scripts. Accepted. Checked: `arm_checks.py f2_checks` registers with python-fido2's default `P1=0x00` before it sends `0x07`, and `t123_client.py test1_allowed_a` prints `NO_REPLY_TIMEOUT` for the register request without `rp.name` (first-pass access log, line 19). The step now opens "Case 2. On the official package the run of case 3 above already shows it: its register request without `rp.name` prints `NO_REPLY_TIMEOUT`.", and says that the `0x07` check stops at case 3 on the official package.
- "Source read at v4.3.15" and row 3d. Accepted. The notes page now says: "Its policy parser was also run from a checkout of `v4.3.15`, and its argument registration service was read at that tag", with a link to `policy.RegisterArgument`. The first pass's notes cite lines 129 to 145 of that file. Row 3d now starts "On `main`,".

## Changes by the author beyond the points

- "use up the PIN retries" in the leads of the notes and PIN pages said more than a qube alone can do: it gets the key from eight retries to five before a replug. Both leads now say: "It can set a PIN on a key that has none, and change a PIN it knows. It can also spend the PIN retries, three each time the key is plugged in." This matches row 1a.
- "It did create one, and nobody registered it." became "It did create one, and no policy file has it.", the wording of the two-key page.
- The #8847 row now links the source of "one PIN call of its own after each info request": `handle_fido2_get_info` calls `_pin_allowed()`, which sends `GET_PIN_RETRIES` through `ctap.ClientPin` (`qctap_proxy.py` lines 96 to 130 at `c3e581b`). The key log of the normal-use run has one `client_pin_get_retries` after each group of info requests.

## Checks after the changes

`render_md.py --check`: 0 errors and 0 warnings on all six pages. One warning, a 133-character URL inside a table cell, was fixed with a reference link. All 14 tables fit the 390 px view, and the phone renders of the findings table and of the proxy-errors steps were looked at. `style-check --kind issue`: 0 FAIL. The one WARN per page is S6 on the `Models used:` trailer, which the disclosure rule keeps on one line.
