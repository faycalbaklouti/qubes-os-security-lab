# qopen-in-vm: the 248-byte limit is applied to the whole path (tracker record only)

Commit `08d3efbe385b` ("qopen-in-vm: limit filename length to mkstemp()") formats the temporary file as
`"%.248s.XXXXXX"` over the whole path passed to `qvm-open-in-vm`, not over the file name. For a path longer than
248 bytes the temporary file for the edited content is created in a parent directory under a truncated name, then
renamed over the original.

What a user sees (live, throwaway `fedora-44-xfce` AppVM, shipped `qubes-core-agent-4.3.48-1.fc44`, nested lab,
KSM on at L0; the edited content was fed on stdin, which is what the other qube returns):

| Case (273-byte path) | shipped binary | binary with `fix03-main.patch` |
|---|---|---|
| A: normal writable directories | edit saved, no stray file | edit saved, no stray file |
| B: file's own directory read-only, parent writable | `Fatal error: rename (Permission denied)`, edit left as a stray `ddd…d.XXXXXX` file in the parent | edit saved to `/tmp/file_edited_in_dvm.*` with the usual "read-only directory" message |
| C: short path | edit saved | edit saved |

So the visible failure needs a path over 248 bytes and a read-only (or differently mounted) leaf directory under a
writable parent. Verdict: real regression, very low impact. Recorded here with the 4-line patch; not submitted
upstream on its own (fewer, higher-value PRs). Log: `logs/f03.log`.
