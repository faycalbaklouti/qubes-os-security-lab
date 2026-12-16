# Council RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5, round 3 (prose, Kicksecure/open-link-confirmation), author Claude Fable 5.1 (prose_writer.py), edits by Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "open-link-confirmation passes its arguments to the browser as is" WITH "open-link-confirmation passes arguments unchanged to the browser"
- REPLACE "This affects only callers that pass untrusted arguments directly to open-link-confirmation or x-www-browser." WITH "Only callers passing untrusted arguments directly to open-link-confirmation or x-www-browser are affected."
- REPLACE "Expected: the argument is refused, or reaches the browser only as a link." WITH "Expected: reject the argument or pass it only as a link."
- REPLACE "Actual: `--proxy-server=http://127.0.0.1:8080` is on chromium's command line as an option." WITH "Actual: the argument appears on chromium's command line as an option."
- REPLACE "I tested all three browser packages in a Debian 13 container, not a Whonix or Kicksecure VM. I checked only the command line, not actual proxy use." WITH "I tested all three packages in a Debian 13 container, not a Whonix or Kicksecure VM. I checked the command line, not proxy use."
- REPLACE "Testing `--` with firefox-esr directly:" WITH "firefox-esr with `--`:"

### Reader

1. open-link-confirmation can pass an untrusted argument to the browser as a command-line option. The report demonstrates this with Chromium and Firefox ESR and points to a proposed fix in #6.

2. Users are affected when a caller passes untrusted arguments directly to open-link-confirmation or x-www-browser. After confirmation, Chromium receives a proxy option, and Firefox ESR can create a browser profile. Actual proxy use wasn't verified.

3. The proposed fix rejects any argument starting with `-` before displaying the confirmation dialog or launching the browser.

4. Adding `--` alone doesn't work reliably. Debian's Chromium wrapper drops it, and Firefox ESR still processes the profile creation option after it.

5. I'd check whether any supported callers rely on passing browser options, whether the fix checks every argument, and whether ordinary links still open on Kicksecure and Whonix. I'd also want the missing proof link resolved.

6. I'd skim these sentences:
   - “On Debian 13, xdg-open and Python's webbrowser reject arguments starting with `-`.”
   - “qubes.OpenURL accepts only http, https and ftp URLs.”
   - “Written with AI assistance: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines” to check the evidence for Firefox profile creation and the behavior of `--`.
