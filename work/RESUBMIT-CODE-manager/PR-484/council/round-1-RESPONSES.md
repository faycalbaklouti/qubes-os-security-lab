# Round 1 (plan) responses, RESUBMIT-CODE-manager-484

Round result: incomplete. GPT 6.3 Astra answered (3 blocking points). Gemini 4 Neon and Gemini 4 Carbon both
timed out after 900 s and returned nothing, so they count as not done (P6); the revised plan goes to round 2
with a short evidence file as context. Author: Claude Opus 5.5.

## Blocking

1. "A removes the record that orders clipboard operations." Accepted. qubes-guid discards a late reply to
   an earlier Ctrl+Shift+C when `.metadata` holds a newer time (xside.c 1397-1414) and discards a paste whose
   metadata time is not older than the key press (1842-1867). Today a stale `.metadata` still holds the last qube
   operation's time, so it can still reject a reply that was overtaken by another qube's copy; deleting the file
   would accept it and let it overwrite the dom0 copy. Plan changed to B: write the dom0 copy's own `.metadata`.
   The time is `time.monotonic()` in milliseconds, masked to 32 bits: Xorg's `GetTimeInMillis()` reads
   CLOCK_MONOTONIC_COARSE when its resolution is at most 1 ms (dom0 has CONFIG_HZ=1000) and CLOCK_MONOTONIC
   otherwise (xserver os/utils.c), so the value is in the X event time domain, at most one tick ahead. No ctypes,
   no X round trip. The live run checks it against qubes-guid's own stamps (a qube copy before and after).
2. "A leaves the image on disk and makes the notification depend on the legacy reader." Accepted. B truncates
   `.image` when it exists, as qui-clipboard's text copy does, and the fresh `.metadata` is what qui-clipboard
   reads (its guard reads `.metadata` only when it is not older than the data file, on main and on release4.3).
   The live run records the widget's notification at 65,000 and 256,000 bytes and checks that `.image` is empty.
3. "T1 tests deletion rather than the clipboard behaviour." Accepted. One test checks the whole state after a
   copy over a qube's image copy: `.bin`, `.source`, `.image` emptied, `.metadata` parsed with `vmname` dom0,
   `data_type` 0, `sent_size`, `copy_action`, `cleared` and the timestamp from a patched `time.monotonic()`.
   The limit test checks that a refused copy leaves the previous clipboard as it was and shows the warning.
   Live: the image paste with the main GUI packages (stock, patched, reverted), an ordinary text copy and
   paste with the 4.3 GUI packages, and full-screen shots of the warning and of each paste.

## Non-blocking

- Keep the change in `copy_text_to_qubes_clipboard()` under the existing lock; C stays a tracker note. Accepted.
- S1 following #361, exact-limit, one-over and multibyte cases, #278 described as pending. Accepted.
- T1 fixture that runs on the base without the new constants. Rejected for the shipped test: `raising=False`
  on two names exists only for our three-arm run and would puzzle a reader. The base arm fails at fixture
  setup (no `CLIPBOARD_IMAGE`), and the reverted arm keeps the constants and reverts only the code, so it fails
  on the assertions; both are recorded. Package lists and the guide's pylint, `make ui res`, Xvfb, coverage
  and screenshot jobs: accepted.
- Unrelated changes dropped; verify that new files stay writable by the daemon. Accepted as a check: both
  run as the dom0 user; the live run lets qubes-guid write `.metadata` after the dom0 copy (no `exit(1)`).
  `.xevent` stays out: qubes-guid on main and release4.3 reads only `.metadata` for the time.
- Separate commits for the size limit and the metadata (#425). Accepted: two commits, each with its test.
- Wording points (symptom first, the button's real label "Copy to global clipboard", "skips its timestamp
  check", "acknowledged" instead of "accepted", "warns at 65,000 bytes", "reads up to 1 MiB of log").
  Accepted for the plan and for FACTS.md.
