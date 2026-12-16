BLOCKING: none

NON-BLOCKING:
- Reject every argument beginning with `-` once, before dispatch. The diff does only that, with an error dialog explaining the refusal. | Keep both hunks.
- `preparation()` owns input validation. `usr/libexec/open-link-confirmation/open-link-confirmation:117` declares the local variable; lines 169-171 perform the only new filter. `final():481` forwards separate arguments, so checking the joined display string would miss later options. | Keep the loop and single rejection branch.
- I searched both launcher scripts and the repository for option filters, `sanitize-string`, and `generic_gui_message.py`. Lines 145-164 already prepare the display text and input type. Lines 129-134 establish the error dialog pattern. No existing helper rejects option arguments. | Keep the existing display values and dialog convention.
- No tests were added or changed. The external `dist-ai` suite covers display sanitization and configuration, but its reported passes on both trees do not establish the new rejection behavior. | No tests or guard-only assertions to delete.
- The filter also rejects `-`, `--`, and relative filenames beginning with `-`. Absolute paths remain usable. On Gateway, matching links now exit 1 instead of reaching the existing refusal at lines 249-255, which exits 0. No existing operators or configuration defaults change. | Keep the common check; removing it from individual dispatch paths would require additional branches.

CHOICE: n/a

VERDICT: ship
