# Council RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2, round 1 (prose, Kicksecure/open-link-confirmation), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 43 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6-body-r2/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`open-link-confirmation` is installed as `x-www-browser` and passes its arguments to the browser unchanged. An argument that starts with `-` is read as a browser option instead of being opened as a link or file." WITH "Browsers read arguments starting with `-` as options rather than links or files. `open-link-confirmation`, installed as `x-www-browser`, passes arguments through unchanged."
- REPLACE "This only affects a program that runs `x-www-browser` directly with an argument it doesn't control." WITH "Only programs that call `x-www-browser` directly with an argument they don't control are affected."
- REPLACE "With default settings the user first sees the argument in the Confirm Open dialog. That dialog is skipped with `link_confirmation_for_links=0` and for the first link opened in a disposable." WITH "By default, Confirm Open shows the argument first. It skips this prompt with `link_confirmation_for_links=0` or for the first link opened in a disposable."
- REPLACE "`preparation()` now refuses any argument that starts with `-`. It shows a `Link Confirm Open ERROR` dialog and exits with 1. This happens before the confirmation dialog, the TemplateVM redirect, or any browser or editor runs." WITH "For any argument starting with `-`, `preparation()` now shows a `Link Confirm Open ERROR` dialog and exits with 1 before confirmation, TemplateVM redirection or launching a browser or editor."
- REPLACE "Adding `--` instead doesn't work, because Debian's chromium wrapper drops it and Firefox ESR keeps parsing options after it (see #5)." WITH "`--` isn't enough: Debian's chromium wrapper drops it and Firefox ESR keeps parsing options after it (see #5)."
- REPLACE "The check also refuses browser options passed on purpose, such as `x-www-browser --new-window <url>`. It refuses relative file names that start with `-` too." WITH "This also rejects intentional browser options such as `x-www-browser --new-window <url>` and relative file names starting with `-`."
- REPLACE "An absolute path like `/home/user/-file` still works, and the error dialog says so." WITH "The error dialog explains that absolute paths like `/home/user/-file` still work."
- REPLACE "With this commit, neither that command nor a `-CreateProfile` after a URL created one, while a normal URL started Tor Browser and Confirm Open still appeared by default." WITH "With this commit, `-CreateProfile` created no profile either alone or after a URL. A normal URL started Tor Browser, and Confirm Open appeared by default."

### Reader

1. `open-link-confirmation` can pass an untrusted link to a browser as a command-line option. The patch rejects arguments starting with `-`, including intentional browser options.

2. Programs that pass untrusted arguments directly to `x-www-browser` can trigger browser actions instead of opening a link. On Whonix-Workstation, this can create a Tor Browser profile. The confirmation prompt normally shows the argument, but some configurations skip it, as does the first link in a disposable.

3. `preparation()` displays an error and exits with status 1 before confirmation, redirection or launching another program. Users can still open files whose names start with `-` by supplying absolute paths.

4. Adding `--` doesn't work consistently. Debian's Chromium wrapper drops it, and Firefox ESR continues parsing options after it.

5. Do any callers we ship intentionally pass browser options? Is there a known caller that passes untrusted input directly? I'd also check that ordinary links and absolute file paths still work, including when confirmation is disabled.

6. I skimmed the disclosure: “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.”

7. Yes. I'd want to see which cases ran against a real browser, which used the stand-in, and whether the tests covered the paths that skip confirmation.
