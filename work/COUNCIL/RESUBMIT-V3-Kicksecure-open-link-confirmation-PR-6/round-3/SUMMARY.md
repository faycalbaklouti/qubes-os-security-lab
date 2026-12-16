# Council RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6, round 3 (prose, Kicksecure/open-link-confirmation), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-Kicksecure-open-link-confirmation-PR-6/round-3/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A link or file name that starts with a dash reaches the browser as a command line option." WITH "The browser receives links and file names starting with a dash as command line options."
- REPLACE "The script behind `x-www-browser` passes its arguments on unchanged, so in a Whonix-Workstation qube `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile." WITH "`x-www-browser` forwards its arguments unchanged. In a Whonix-Workstation qube, `x-www-browser -CreateProfile <name>` makes Tor Browser create that profile."
- REPLACE "This only affects a program that runs `x-www-browser` directly with an argument it doesn't control." WITH "Only direct callers of `x-www-browser` that pass an argument they don't control are affected."
- REPLACE "With default settings the Confirm Open dialog shows the argument first. That dialog is skipped when `link_confirmation_for_links=0`, and also for the first link opened in a disposable." WITH "By default, Confirm Open shows the argument first. It is skipped when `link_confirmation_for_links=0` or for the first link opened in a disposable."
- REPLACE "With this change `preparation()` refuses any argument that starts with `-`." WITH "`preparation()` now refuses any argument starting with `-`."
- REPLACE "This happens before the confirmation dialog, the TemplateVM redirect or any browser or editor runs." WITH "The check precedes confirmation, the TemplateVM redirect and any browser or editor launch."
- REPLACE "Adding `--` would not be enough. Debian's `chromium` wrapper drops it, and Firefox ESR keeps parsing options after it (container tests in #5)." WITH "`--` isn't enough: Debian's `chromium` wrapper drops it, and Firefox ESR keeps parsing options after it (#5)."
- REPLACE "The trade-off is that a relative file name starting with `-` is refused too." WITH "This also rejects relative file names starting with `-`."
- REPLACE "I tested on Qubes OS 4.3.2 in a throwaway Whonix-Workstation 18 qube with Tor Browser, using packages built from the base and from this commit." WITH "I tested packages built from the base and this commit with Tor Browser in a throwaway Whonix-Workstation 18 qube on Qubes OS 4.3.2."
- REPLACE "A normal URL still starts Tor Browser, and with default settings the usual Confirm Open dialog appears." WITH "A normal URL starts Tor Browser. Confirm Open appears by default."

### Reader

1. `x-www-browser` passes links and file names straight to the browser, which can interpret them as command line options. The patch rejects arguments beginning with a dash before they reach the browser.

2. Direct callers of `x-www-browser` that accept input they don't control can unintentionally invoke browser commands. On Whonix-Workstation, that can create a Tor Browser profile. The usual confirmation prompt is skipped in two configurations. `xdg-open`, Python's `webbrowser` and `qubes.OpenURL` already reject these arguments.

3. `preparation()` rejects any argument starting with `-`, displays an error and exits with status 1 before confirmation, redirection or launch. Users can still open files whose names start with a dash by supplying an absolute path.

4. Adding `--` wouldn't reliably stop option parsing. Debian's Chromium wrapper drops it, and Firefox ESR continues parsing options after it.

5. I'd check that the validation covers every argument, including later arguments, and that ordinary links and absolute file paths still work. I'd also check whether any supported callers intentionally pass browser options through this wrapper.

6. I would have skimmed these sentences:
   > `x-www-browser` forwards its arguments unchanged.

   > Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a Debian container, with no step checked by hand.

7. Yes. I'd want to see the before and after results on Whonix-Workstation, particularly with confirmation disabled, and the regression check for opening legitimate files.
