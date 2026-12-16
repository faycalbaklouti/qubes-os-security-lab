1. `open-link-confirmation` can pass an untrusted link to a browser as a command-line option. The patch rejects arguments starting with `-`, including intentional browser options.

2. Programs that pass untrusted arguments directly to `x-www-browser` can trigger browser actions instead of opening a link. On Whonix-Workstation, this can create a Tor Browser profile. The confirmation prompt normally shows the argument, but some configurations skip it, as does the first link in a disposable.

3. `preparation()` displays an error and exits with status 1 before confirmation, redirection or launching another program. Users can still open files whose names start with `-` by supplying absolute paths.

4. Adding `--` doesn't work consistently. Debian's Chromium wrapper drops it, and Firefox ESR continues parsing options after it.

5. Do any callers we ship intentionally pass browser options? Is there a known caller that passes untrusted input directly? I'd also check that ordinary links and absolute file paths still work, including when confirmation is disabled.

6. I skimmed the disclosure: “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.”

7. Yes. I'd want to see which cases ran against a real browser, which used the stand-in, and whether the tests covered the paths that skip confirmation.
