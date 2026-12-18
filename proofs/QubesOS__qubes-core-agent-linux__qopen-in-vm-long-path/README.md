# qopen-in-vm: the 248-byte limit is applied to the whole path (tracker record only)

An edit made in another qube can be left as a stray file in a parent directory. When the path of the file is longer than 248 bytes and the cutoff falls inside a directory name, the edited copy is first written under a cut-off name in that parent directory. It is then renamed over the original. If the directory of the file is read-only and the parent is writable, the rename fails and the edit stays behind. This is a real regression with very low impact. Its 4-line patch is recorded here and was not sent upstream.

## Result

| Case | shipped binary | patched binary |
|---|---|---|
| A: 273-byte path, normal writable directories | edit saved, no stray file | edit saved, no stray file |
| B: 273-byte path, directory of the file read-only, parent writable | **`Fatal error: rename (error type: Permission denied)`**, edit left as a stray `ddd…d.XXXXXX` file in the parent | edit saved to a copy in `/tmp`, with the usual "read-only directory" message |
| C: short path | edit saved | edit saved |

So the visible failure needs two things: a path whose first 248 bytes end inside a directory name, and a read-only (or differently mounted) leaf directory under a writable parent. Here the cutoff falls inside the last directory name, the fourth `ddd…d`, so the stray file lands one level up. With the patch, case B saves the edit as `/tmp/file_edited_in_dvm.*`.

Raw log: [`logs/f03.log`](logs/f03.log). The patch is [`fix03-main.patch`](fix03-main.patch), and the script that ran in the qube is [`f03_guest.sh`](f03_guest.sh).

## Cause

Commit [`08d3efbe385b`](https://github.com/QubesOS/qubes-core-agent-linux/commit/08d3efbe385b424fb30ce2f16292bff8f446e872), "qopen-in-vm: limit filename length to mkstemp()", formats the temporary file as `"%.248s.XXXXXX"` over the whole path passed to `qvm-open-in-vm`, not over the file name.

## How it was tested

The run was live, in a throwaway app qube based on `fedora-44-xfce` with the shipped `qubes-core-agent-4.3.48-1.fc44`. The patched binary was built from v4.3.48 plus `fix03-main.patch`. The edited content was fed on stdin, which is what the other qube returns.

The Qubes OS system ran nested under KVM. KSM was on at the outer host. The test measures pass or fail, not a timing or memory figure.

Models used: finding by Gemini 4 Carbon, tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
