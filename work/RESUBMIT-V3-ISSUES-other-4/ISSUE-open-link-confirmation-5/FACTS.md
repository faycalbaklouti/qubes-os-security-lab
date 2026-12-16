# FACTS for Kicksecure/open-link-confirmation#5 (rewrite of our own issue body)

Title (unchanged): Arguments starting with '-' are passed as browser command-line options [bug:low]

- Symptom: open-link-confirmation (the x-www-browser wrapper) hands a link or file argument that starts with `-` to the browser unchanged, so the browser takes it as a command-line option instead of a link.
- When it matters: only when something calls open-link-confirmation / x-www-browser directly with an argument it doesn't control. xdg-open and the Python webbrowser module in Debian 13 refuse an argument that starts with a dash, and qubes.OpenURL accepts only http, https and ftp URLs. (PR #6 refers to #5 for exactly this point, so it must be in the text.)
- Why adding `--` isn't enough: Debian's chromium wrapper drops `--`, and firefox-esr still runs `--CreateProfile=...` after `--`.
- Steps (Debian 13 with chromium installed and open-link-confirmation from master 064fb33c, 3:9.5-1):
  1. Run `/usr/libexec/open-link-confirmation/open-link-confirmation --proxy-server=http://127.0.0.1:8080` and accept the Confirm Open dialog.
  2. Look at the chromium process's command line (for example `ps -o args= -C chromium`).
- Expected: the argument is refused, or reaches the browser only as a link.
- Actual: `--proxy-server=http://127.0.0.1:8080` is on chromium's command line as an option. With brave-browser it is the browser's only argument. With firefox-esr, `--CreateProfile=injected` creates a profile named `injected`.
- These results come from a Debian 13 container with the real chromium, firefox-esr and brave-browser packages, not from a Whonix or Kicksecure VM. (PR #6 refers to #5 for these container tests.) The test checked the command line; it didn't check whether the browser then used the proxy.
- Decisive lines for the fold (verbatim; "pre" is the unpatched script; "[...]" stands for eight default Debian chromium flags):
```
pre chromium        --proxy-server=http://127.0.0.1:8080       rc=0
      chromium-binary argv: [...] [--proxy-server=http://127.0.0.1:8080]
pre brave-browser   --proxy-server=http://127.0.0.1:8080       rc=0
      brave-binary argv: [--proxy-server=http://127.0.0.1:8080]
pre firefox-esr     --CreateProfile=injected                   rc=0
      firefox profiles.ini: contains Name=injected (option was executed)
```
  and, as a separate check of `--` (firefox-esr called directly, not through open-link-confirmation):
```
$ MOZ_HEADLESS=1 firefox-esr -- --CreateProfile=injected
rc=0
./.config/mozilla/firefox/profiles.ini:Name=injected
```
- Cause: the script passes "$@" to the browser as is: https://github.com/Kicksecure/open-link-confirmation/blob/064fb33cfbbfd9559f4fcdc9e07a482280eff0c3/usr/libexec/open-link-confirmation/open-link-confirmation#L463
- Proposed fix: #6 (open), which refuses any argument that starts with `-` before the dialog and the browser run. The PR has the explanation and a test on Qubes-Whonix 18 with Tor Browser. Say "#6 proposes a fix", don't explain it further.
- Full logs: PROOF_URL
- Disclosure facts: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.

Format rules for this text:
- Kicksecure has no issue template: plain paragraphs, no headings. Steps as a short numbered list or one code block. Expected and Actual one line each.
- Exactly one plain <details><summary>...</summary> fold (non-bold summary) with the decisive lines below; no "Testing and verification" spoiler (that is for PRs).
- The proof link is written literally as PROOF_URL (the publisher replaces it). Use it once, e.g. "Full logs: PROOF_URL".
- No security claim of any kind (this is a bug, tagged [bug:low]).
- Last line, exactly one sentence: Written with AI assistance: <what the AI did and what was checked by hand>.
- Name the issue's pull request as "#N" (same repository).
