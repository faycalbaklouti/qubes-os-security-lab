# Council RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5, round 2 (prose, Kicksecure/open-link-confirmation), author Claude Fable 5.1 (prose_writer.py), edits by Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 36 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-4-open-link-confirmation-5/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If an argument starts with `-`, the browser takes it as a command-line option instead of a link." WITH "The browser treats arguments starting with `-` as options, not links."
- REPLACE "This only matters when something calls open-link-confirmation or x-www-browser directly with an argument it doesn't control." WITH "This affects only callers that pass untrusted arguments directly to open-link-confirmation or x-www-browser."
- REPLACE "xdg-open and the Python webbrowser module in Debian 13 refuse an argument that starts with a dash, and qubes.OpenURL accepts only http, https and ftp URLs." WITH "On Debian 13, xdg-open and Python's webbrowser reject arguments starting with `-`. qubes.OpenURL accepts only http, https and ftp URLs."
- REPLACE "Steps, on Debian 13 with chromium installed and open-link-confirmation from master (064fb33c, 3:9.5-1):" WITH "Steps on Debian 13 with chromium and open-link-confirmation from master (064fb33c, 3:9.5-1):"
- REPLACE "With brave-browser it is the browser's only argument." WITH "It is brave-browser's only argument."
- REPLACE "I ran this in a Debian 13 container with the real chromium, firefox-esr and brave-browser packages, not in a Whonix or Kicksecure VM." WITH "I tested all three browser packages in a Debian 13 container, not a Whonix or Kicksecure VM."
- REPLACE "I checked the command line only, not whether the browser then used the proxy." WITH "I checked only the command line, not actual proxy use."
- REPLACE "The `--` check, with firefox-esr called directly rather than through open-link-confirmation:" WITH "Testing `--` with firefox-esr directly:"

### Reader

1. `open-link-confirmation` can pass a browser option through the confirmation dialog as though it were a link. The report shows this with Chromium, Brave and Firefox ESR and explains why adding `--` alone wouldn't fix it.

2. Callers that pass untrusted arguments directly to `open-link-confirmation` or `x-www-browser` can let someone else supply browser options. The report shows Firefox creating a profile. It doesn't establish that Chromium used the supplied proxy or identify an affected caller in a default installation.

3. Not stated. The text points to #6 for the proposed fix.

4. Not stated. It explains why `--` is insufficient, but doesn't describe the approach in #6.

5. Which real callers pass untrusted arguments directly? I'd check that #6 rejects option-like arguments before launching any browser, still opens ordinary links and works with the browser packages shipped in Kicksecure and Whonix. I'd also want a working link in place of `PROOF_URL`.

6. I would have skimmed these sentences:
   - “It is brave-browser's only argument.”
   - “Written with AI assistance: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check the Firefox profile creation result, since it demonstrates an actual browser action beyond the command line.
