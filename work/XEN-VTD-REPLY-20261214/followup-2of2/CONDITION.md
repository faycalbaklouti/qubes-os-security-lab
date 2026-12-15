# When 2/2 may go out

Send `0002-VT-d-check-the-index-before-reading-the-RMRR-device-.patch` only if Jan Beulich or another Xen
maintainer asks for it in this thread after reading our reply (for example "please send it" or "yes, resend").
Then use `hsend-command.txt` (dry run first). It goes out as a reply to the cover letter
`<179711021235.3735659.5086459426218107048@proton.me>`, so the archive shows the series complete.

Do not send it:
- together with the reply (hsend.py would thread it under the reply, not under the cover letter);
- because of the old plan in `JUDGE-QUEUE/held/XKe2e2-xen-xen-vtd-fault-regs-rmrr.md`, which this item
  supersedes;
- if the maintainers answer that Xen can't take patches without a real-name Signed-off-by, or ask for bug
  reports instead. Then 2/2 stays in our tracker, and the held file records that.

What changed against the held kit file: only the note below `---`. It now says why 2/2 comes late, asks the
same question as 1/2 and names the current base. The commit message and diff are byte for byte the ones
prepared on 12 Dec. `git apply --check` is OK on staging 8deb1ca947a0 (`CHECK.md`).
If Jan answers before this is sent, change the line "after Jan asked about it in this thread" to match what
he actually asked.
