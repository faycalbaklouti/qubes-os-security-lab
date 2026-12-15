# Round 3 (prose): answers to every point

Author: anthropic/claude-opus-5-5 (from about 11:35 UTC over the ai-gateway-anthropic route, same model). Result of the round: blocking, 6 blocking points from 3 valid critiques. The critic in the Fable 5.2 slot was answered by Claude Opus 5.5: its session shows 41 error turns on Claude Fable 5.2 and 5.1, then 12 turns and the final answer on ai-gateway-anthropic/claude-opus-5-5. That critique is not independent of the author's model, so it is answered below like the others but not counted as a second family. GPT 6.3 Astra and Gemini 4 Neon answered on their own models.

Size: round-3 input 38 files, 5,040 lines; after the changes 38 files, 5,042 lines. Text was cut in places (the access setup listing, the token-count block, a repeated sentence) and added where critics asked for a fact (the `ask` rule, why the exclude-list answer is no finding, the source links of the shell-injection check, the release split on the Global Config page).

Where two critics asked for opposite changes, the rule text decided. Gemini 4 Neon asked to replace `'s` with `of` (W12); Claude Opus 5.5 asked for the reverse. W12 forbids `'s` only on programs, files and identifiers and allows one per sentence elsewhere, so the possessives on keys, rules and passes stay, and the stilted `of` chains that Opus named were rewritten.

## openai/gpt-6.3-astra

Blocking

1. Global Config page: "None of this is in a release" contradicts item 3. Accepted. The page now says: "Items 1, 2 and 4 are only on `main`, in no release. Item 3 is in 4.3.26 too, and it has no effect under the default policy." The notes page no longer says "Tested as `4.3.26-1.fc41`": "Installed in dom0 as `4.3.26-1.fc41`, not opened." The second-pass environment log shows only `rpm -V` of the installed package (`RPM_V_CLEAN`), and the 4.3.26 rows are from the source of the tag.
2. "Reproduced six" while #11208 is a Chromium timeout. Accepted. The issue's own text describes the browser stopping after the PIN prompt and names no cause. The notes page now says five showed the symptom of the issue; for #11208 the runs show the PIN token request failing at the key, not the timeout in Chromium; for #8847 one part only; no browser was run. The lead says "five open upstream issues, and parts of two more".
3. "Without the rule a key that asks for a PIN can't be used from that qube" claims more than the test. Accepted. The `0x36` result came from a qube that had the rule and sent no PIN. All three places (notes, PIN page, Global Config page) now say: "Without the rule, the qube can't give the PIN through the proxy. In the test, a key with a PIN refused a registration that came without the PIN (`0x36`)."
4. Hardware-key claims on the two-key page. Accepted. The section opens with "Neither run used a hardware key", marks the touch and storage behaviour as "normally", and ends with "The runs show neither what a physical key keeps nor whether a discoverable credential stays on the second key."
5. Model lines credited reviews in advance. Accepted. Every `Models used:` line now names only critics with a valid answer in rounds 1 to 3: GPT 6.3 Astra (rounds 1 and 3), Gemini 4 Neon (1, 2, 3), Claude Opus 5.5 (1, 2, and 3 in the Fable slot). Gemini 4 Carbon is gone: it never gave a valid answer. Round 4 is reconciled the same way before handoff.

Non-blocking

- Notes lead (W7, S6, T1). Accepted: "A qube without a policy rule could not reach the security key through the CTAP proxy, and a qube could not sign with a credential that another qube registered. The audit found no Qubes OS security issue in the proxy."
- "The audit has four findings, in the eight rows" (W8, T6). Accepted: "The audit found seven low-priority bugs and one design note. The table below has them in eight rows, under the four findings of the first pass." Row 2 is now "Four error-handling bugs in the client proxy and the request parser".
- Narration around the corrections (S3, T6, T7). Accepted for the first two: "Where the two passes disagree, the verdict of the second pass stands." and "A last check against the logs and the upstream pages changed four more claims:". Rejected in part for the third: the brief asks for every refuted claim with its reason, so the page says that none was refuted, in specific words: "No claim of the first pass was wrong as a whole. Each correction above narrows a claim or lowers its rating."
- Access page "also when", "both got the same results". Accepted: "even when"; "The second pass repeated most checks and got the same results. The table marks the ones it did not repeat." The sentence after the table that said the same was removed.
- KSM "in each log header", "only for the memory figure". Accepted. The page names the two logs whose headers record `KSM=0` (first-pass access log, second-pass environment log), says both passes ran on the same boot, and says KSM off means it could not affect the memory figure or the two-key timing. Eleven of the 17 logs carry the header; the six without it are named in this lane's notes.
- PIN page "Both were shown", "is read from the source". Accepted: "Two passes showed both on Qubes OS 4.3.2 ..."; "Both passes measured only the `ctap.GetInfo` service. The source shows the same unlimited read in all four".
- PIN page "So that run is no before-result. The live run ... is". Accepted, with Gemini's link point: the log link now sits on the unit-test sentence; "So the unit tests give no before-result. The live run on the official package, in the table above, is the before-result."
- Proxy-errors "That is the value the U2F specification gives" (W7). Accepted: "A U2F registration with `P1` set to `0x00`, the value that the U2F specification gives, is refused with status `6A80`."
- Proxy-errors "All commands run in `work-a`". Accepted: "Run the commands below in `work-a`. The policy file of case 1 goes in dom0, and the software key runs in the USB qube."
- Two-key lead (S3, T2). Accepted: "With two keys, the service in the USB qube writes the first answer at once. But it exits only when the second key has finished too, and the client waits for that exit."
- Global Config "The commit intends the rule", "both are what the code is meant to write". Accepted: "The commit that added the rule implements the two CTAP services for the tab, its tests expect the rule, and QubesOS/qubes-issues#8604 asked for it." The inference about item 3 is gone: "Those tests expect the rules of item 1 and the file of item 3." Row 3a of the notes page says "the tests of the commit that added the rule expect it".
- "No upstream report covered" (W4, T7). Accepted on both pages: "The audit read the titles of the 41 issues ... and of the 29 pull requests ... None of them names the request size or the empty request." and "None of them describes this."
- `[...]` for discontinuous excerpts. Accepted. Each `text` block was compared line by line with its log. The two-key excerpt now has `[...]` where lines are left out. The PIN excerpt now includes the skipped section header, so it is one contiguous run of lines 5 to 11. The two token-count lines of the access page came from two logs and are now one sentence with the counts. The package listing of the access page is introduced as "The package versions:", not as log output; the example policy is described as put together.
- Evidence placement and classification. Kept as is, as the critic advises.

## ai-gateway/gemini/gemini-4-neon

Non-blocking (no blocking points)

- "None of this is in a release". Accepted, as GPT point 1.
- Link on the wrong sentence. Accepted, as above.
- Model lines name Gemini 4 Carbon in advance. Accepted, as GPT point 5.
- Line 87 blames only the first pass for the orphan credential. Accepted in part. The first pass says that the second key leaks an orphan credential; the second pass says that it creates one, which the software key log shows. The bullet now says exactly that, and that for non-discoverable credentials a hardware key normally stores nothing, and that no hardware key was tested.
- Rules for single PIN commands listed as errors: only `@anyvm` rules were tested. Accepted on both pages: "lists them as errors when their source is `@anyvm` and they are in the policy file of its U2F tab".
- Row 3c evidence. Accepted: "Source, and the saved file in the handler run."
- Shell-injection check without source links. Accepted: links to the two call sites (`qctap_proxy.py` lines 71 to 74, `qctap_make_credential.py` lines 69 to 73), the `qubes-rpc` folder and the package script, all at `c3e581b`.
- `/tmp/utest_u` in the pytest log. Rejected: the path is in the source log as it is (44 lines in both), it is a scratch directory of the test and names nothing internal, so nothing was changed and the names section has nothing to say.
- Placeholder style. Accepted for everything a reader types: `CRED_HASH` on the proxy-errors page, `STATE_A_JSON` and `STATE_B_JSON` on the access page, each with what goes in its place, next to the existing `USB_QUBE` and `CLIENT_QUBE`. Kept for `<qube>` and `<USB qube>` on the Global Config page: that line shows the pattern of a rule the tab writes, not a command to type.
- W12 possessives. Rejected, for the reason at the top: the rule allows them, and the other critic asked for more of them.
- S8 and idiom. Accepted: "A qube then can't set one."; "Version 2.0.8 can't take a rule for a single PIN command"; "even when"; "The setup is the same as in the access control proof".
- S3 in the cause sentences. Accepted: "But the response wrapper sends the cached original bytes, so the client gets the list anyway."; "A CTAP2 error leaves the handler as an exception, and the handler writes no answer."
- S2, S7, S6. Accepted: "The first pass logged its reset, credential management and configuration requests in section 5b of its test 5 log."; the "How" bullets are parallel noun phrases ("A software key in the USB qube: ..."); the two `swtoken.py` commands are a code block under step 1 (checked in the phone and desktop render); the list items of the names sections end with periods.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

Blocking

1. Model lines name reviewers without a record. Accepted, as GPT point 5. The critic of this slot is named by the model that answered it, Claude Opus 5.5.

Non-blocking

- "both got the same results". Accepted, as GPT.
- KSM sentence. Accepted, as GPT.
- "even when". Accepted.
- `of` chains. Accepted for the stilted ones: "a Qubes OS security issue" (all pages), "the key's PIN", "the proxy's four services", "that key's answer is discarded", "Calls from `unpermitted` left the key's operation count unchanged", "the second pass's check of the patch files".
- "The key was software:". Accepted, as Gemini's S7 point.
- "The claims were checked ... Four more changed". Accepted: "A last check against the logs and the upstream pages changed four more claims:".
- Global Config title. Accepted: "Global Config on `main`: the new CTAP rule allows every PIN command, and three low-priority bugs in the U2F tab". No page links to an anchor of the old title.
- `ask` rules in "Am I affected". Accepted: "With an `ask` rule, dom0 shows a confirmation prompt first."
- Why the exclude-list answer is no finding. Accepted: "This is not counted as a finding: the caller must already know the ID of the other credential, and the CTAP specification defines this answer for a credential in the exclude list."

## Checks after the changes

`render_md.py --check` 0 errors and 0 warnings on all six pages; all tables fit the 390 px view; the nested code block of the two-key steps renders in its list item at both widths. `style-check --kind issue` 0 FAIL on all six; the one WARN per page is S6 on the one-line `Models used:` trailer. Every page was read again in full after the last edit.
