# J2 judge: L1c kits (u2f, pdf-converter x2, split-ssh)

Nothing was posted. One kit is a duplicate and must not go out. The other three change form, and none may
go out before the end-to-end run in its `e2e_plan` (in `verdicts.json`) is done and the proof is published.

| Kit | Verdict | Tag | Form | Main required change |
|---|---|---|---|---|
| u2f-ctap2-multi-credential | DO_NOT_SEND | none | nothing | Duplicate: reported with a fix on qubes-app-u2f#43 on 25 Nov, acknowledged by the maintainer |
| pdf-converter-archive-exdev | SEND_CHANGED | `[low priority]` | issue + one-line PR | Run with the patched RPM on perf2bm first; `/tmp` reproducer; drop the file-manager claim |
| pdf-converter-pages-metadata | SEND_CHANGED | `[low priority]` | issue only | Drop the PR; claim only the Title field; paste the live output |
| split-ssh-agent-filter | SEND_CHANGED | none (comment) | one comment on qubes-issues#1962 | No new issue: the gap is already described there; test live first |

## What I checked myself

- u2f: reran the lane's python-fido2 harness. 2.0.7 passes, 0df9e9b and main c3e581b fail, the fix passes
  (`logs/u2f-rerun.log`). The bug is real, harness tier.
- pdf-converter: reran both container tests on main 7ea66b6 (`logs/pdf-exdev-rerun.log`,
  `logs/pdf-pages-rerun.log`). Then ran both live on the bare-metal host perf2bm, Qubes OS 4.3.2,
  shipped qubes-pdf-converter 2.2.1-1.fc44, in a throwaway qube (`logs/live-pdf-perf2bm.log`):
  - `/tmp/doc.pdf`: `[Errno 18] Invalid cross-device link`, 0/1, exit 1, original left in `/tmp`.
  - same PDF in the home directory: 1/1.
  - PDF titled `Summary (Pages: 1-4)`: `invalid literal for int()`, 0/1, exit 1.
  - `/tmp/doc2.pdf` with the one-line change edited into the installed `client.py`: 1/1, original archived.
    This is not the packaged fix, so it does not replace the end-to-end run.
- split-ssh: reran the container test on main b7082e9 (`logs/split-ssh-rerun.log`). Confirmed.
- The same pdf run in the nested lab gave no result: the first conversion did not finish in 11 minutes.
  I stopped it and removed the throwaway qube `j2-pdf`; nothing else was changed there.

## Why each verdict

**u2f.** The lane says nobody reported this. That is wrong. maceodoumene described the same bug, with the same
commit and a fix, in a comment on the maintainer's PR #43 on 25 Nov. piotrbartman answered "You're right" and
asked for one change (don't ask again for the same credential under its bare form); the reporter posted an
updated fix with four tests and offered a follow-up PR. The lane's variant rebased on #43 does exactly what
piotrbartman objected to: in my rerun the key was asked `[A],[A],[B],[B]`. Our account's earlier review on #43
was withdrawn as off-scope, and the scope rule forbids posting there. Record it in the tracker as confirmed
and already reported by someone else. Revisit only if #43 merges without the fix and no follow-up appears.

**pdf archive.** Real, default package, reproduced live, one-line fix with an API the same function already
uses. Low priority is right: no data loss, and copying the file home first works. The texts need the live
evidence, the `/tmp` reproducer, and no file-manager claim unless that path is run.

**pdf "Pages:".** Real and reproduced live, but the trigger is rare. A second PR for it is the kind of minor PR
the maintainer asked not to get. An issue that names the one-word fix reports the bug without adding to the
review queue. The texts list title, subject, keywords and author, but only the title was tested.

**Packaging of the two pdf items.** One issue + one PR for the archive bug, one issue without PR for
"Pages:". A combined issue is out (maintainers want separate issues for separate problems), and a combined PR
breaks the one-problem rule.

**split-ssh.** The missing filter is already on record in qubes-issues#1962: marmarek's idea in 2017,
ben-grande's "the biggest problem" in January, hippalectryon-0's list of open items in October. A new issue
asking whether a filter is wanted repeats that. What we can add is a tested filter, so the right form is one
short comment there after a live run. Two claims in the texts were never demonstrated (a client adding its
own keys; loading a PKCS#11 library), and no real `ssh` login went through the filter.

## Files

- `verdicts.json`: verdicts, required changes, duplicate links, and `e2e_plan` per kit.
- `logs/`: my reruns and the live log. `logs/bm-pdf.sh` is the script that produced the live log.
