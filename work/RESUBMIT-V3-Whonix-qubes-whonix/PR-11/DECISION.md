# Whonix/qubes-whonix#11: decision

Decision: rewrite the code. Keep the commit layout (one fix commit), the title and kind `[bug:low]`.

## Why not keep it

- Authorship. RESUBMIT-ATTRIB/attribution.json (updated by DEEP-ATTRIB) says the patch on head `b392e8c9` was written by Kimi K3.1 Pro (session "Kimi audit Kicksecure+Whonix siblings", 29 of 33 added lines). The brief says code that a non-Claude model wrote is written again in this lane. This lane runs on Claude Opus 5.5 (Fable 5.2 access is constrained, so the writer gate fell back to Opus).
- Shape. The head adds a 46-line `secure_update_open()` that re-implements `open()` for two call sites: it walks every path component by hand, rejects `.`/`..`, maps modes to flags itself, and ends with a `try: os.close() except OSError: pass` that hides errors. It also changes the write path for every file, `/etc` included, to `errors="surrogateescape"`, which is a separate fix (C1.6, C3.3).

## Owner note (C1.2)

1. Owner: `replace_ip()` in `usr/lib/qubes-whonix/replace-ips`. It opens each file of `SEARCH_AND_REPLACE_FILE_LIST` as root, once to read and once to write. Only the two `/home/user/...` entries in the Workstation list are under the user's control.
2. Existing helper: the builtin `open()` already accepts an `opener` callable that returns a file descriptor. Using it keeps both call sites as they are (same mode, encoding and error handling) and puts the rule in one function. Searched the file for other open helpers: none (`get_ip_address()` and the `ip_file` write use root-owned `/var/cache/qubes-whonix`, not user paths).
3. Siblings: `get_ip_address()` reads `/var/cache/qubes-whonix/*` and `replace_ip()` writes `ip_file` there; both are root-owned and not reachable by the user. Not changed.
4. Places this patch will change: one new opener function; the two `open()` calls in `replace_ip()` get `opener=` added.

## The rule the opener enforces, and why that one

For paths under `/home/`: open the last component with `O_NOFOLLOW | O_NONBLOCK`, then `fstat()` the descriptor and require a regular file owned by the owner of that home directory. Truncation for writing happens after the check (`ftruncate`), and `O_CREAT` is dropped so a file removed in the meantime is not recreated by root.

- The ownership check is what keeps root inside the user's rights: root then only rewrites files the user owns and could rewrite anyway. It also covers a symlinked parent directory (anything root-owned or owned by another account, such as `sysmaint` under user-sysmaint-split, is refused) and a hard link to someone else's file, so a component-by-component walk is not needed.
- `O_NOFOLLOW` refuses a symlink as the last component; `O_NONBLOCK` plus the regular-file check stops a FIFO from hanging `qubes-whonix-postinit.service` at boot.
- Paths outside `/home/` keep the exact default behaviour (`os.open(path, flags, 0o666)` is what `open()` does without an opener).

Behaviour difference against the old head: a config path that goes through a symlinked parent directory to a user-owned file is now still updated (the old head skipped it). A symlink as the last component is skipped with the existing error message, as before.

## Out of scope (tracker note, not this PR)

- On master, the write uses `encoding="utf-8"` without `errors="surrogateescape"`, so a non-UTF-8 file that contains an old IP is truncated and then left empty when the write fails. After this fix that can only hit files the user owns, so it is a reliability bug of its own, not part of #10's boundary issue.

## Tests

The repository has no test suite; its CI runs bandit and CodeQL only (`.github/workflows/`). So the branch is one fix commit, and the edge cases are checked by an external harness that runs the real script as root in a container, plus the end-to-end boot test in a Whonix-Workstation 18 qube.
