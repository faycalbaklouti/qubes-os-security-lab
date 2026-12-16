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
