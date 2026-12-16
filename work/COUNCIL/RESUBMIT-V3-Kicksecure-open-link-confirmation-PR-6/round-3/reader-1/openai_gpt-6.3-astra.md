1. `x-www-browser` passes links and file names straight to the browser, which can interpret them as command line options. The patch rejects arguments beginning with a dash before they reach the browser.

2. Direct callers of `x-www-browser` that accept input they don't control can unintentionally invoke browser commands. On Whonix-Workstation, that can create a Tor Browser profile. The usual confirmation prompt is skipped in two configurations. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already reject these arguments.

3. `preparation()` rejects any argument starting with `-`, displays an error and exits with status 1 before confirmation, redirection or launch. Users can still open files whose names start with a dash by supplying an absolute path.

4. Adding `--` wouldn't reliably stop option parsing. Debian's Chromium wrapper drops it, and Firefox ESR continues parsing options after it.

5. I'd check that the validation covers every argument, including later arguments, and that ordinary links and absolute file paths still work. I'd also check whether any supported callers intentionally pass browser options through this wrapper.

6. I would have skimmed these sentences:
   > `x-www-browser` forwards its arguments unchanged.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.

7. Yes. I'd want to see the before and after results on Whonix-Workstation, particularly with confirmation disabled, and the regression check for opening legitimate files.
