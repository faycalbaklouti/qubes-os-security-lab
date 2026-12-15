# RCALW2A-709 round 1 (plan): responses

Author: Claude Opus 5.5. Critics with a valid answer: GPT 6.3 Astra, Gemini 4 Neon; Gemini 4 Carbon timed out
(not counted). Outcome codes: fixed (in the owner, no new branch), new-branch (only if reproduced), tracker (out of
scope, own item), rejected (with reason).

`git diff --shortstat origin/main` before this round (posted head 594b7e6f): 3 files changed, 87 insertions(+),
1 deletion(-). After (w2a-709, 3e461bf6): 1 file changed, 1 insertion(+), 1 deletion(-). Code unchanged by this
round; the answers change the verification plan and the commit message.

## Gemini 4 Neon, blocking

1. Boot B never runs disable_persistent_usrlocal(). Fixed in the plan: a boot C with custom-persist on and no
   /persist entries, so both flags are created and both mount units are skipped.
2. Fedora only, no must-keep-working list. Fixed in the plan: the same boots in a Debian 13 template with the .deb;
   checked in every boot: qubes-mount-dirs result, the state and ConditionResult of home.mount, usr-local.mount and
   rw.mount, qubes-bind-dirs.service, failed units, markers in ~ and /usr/local surviving a reboot where persistent
   and gone where not, writing to ~/ as the user.
3. The set -e explanation. Fixed: the plan text was wrong (the failing left side of && never trips set -e); the
   commit message never named set -e and now says: without systemd and with /usr/local not persistent, the
   "under_systemd && ..." list before it returns 1, and qubes-core-early checks the exit status.

## Gemini 4 Neon, non-blocking

- Base SHA, backport, package repository: fixed in the records. main 573c5c05 (version 4.4.2, the R4.4 branch);
  tested on v4.3.48 (e1cf5585) with the commit cherry-picked; the changed lines are the same set in both. main's
  extra changes to mount-dirs.sh and init/functions (ff419e71 ephemeral storage, a89634aa template bail-out) write
  no unit file and call no systemctl. Template packages from Qubes R4.3 current.
- Prefix WARN: kept `mount-dirs:`; merged a89634aa ("mount-dirs: bail out custom-persist for TemplateVMs") uses it.
- Owner wording: fixed in the plan: vm-systemd/setup-minimal-vm has its own daemon-reload for its zram drop-in,
  unrelated to this one; the side-effect sentence in the message stays (units linked into /rw).
- Unit-state comparison: fixed: named units are asserted; the full list is compared with dev-disk-by* and sys-*
  device units left out, and the filter is written next to the diff.
- Packaging, duplicates, body: fixed: the test file and its spec line are gone; no other open PR touches the line
  (our own #709 only); the body is written again from FACTS.md after the shape review.
- D0 faults in PLAN.md: internal text; the commit message passes style-check with one WARN (the prefix, above).

## GPT 6.3 Astra, blocking

1. Debian. Fixed (as Neon 2).
2. Removing the test loses two checks. Fixed partly: the empty custom-persist case is boot C; the exit status
   without systemd is checked outside the patch by running the posted PR's own test file once against main, the
   revision, and the revision without `exit 0` (scratch check, recorded in the proof). The behaviour of that path is
   unchanged by construction: main ends `... || exit 0`, the revision ends `exit 0`.
3. Persistence check. Fixed: distinct markers in ~ and /usr/local, a reboot with the same configuration, and which
   survive; mount sources and both units' ConditionResult recorded.
4. /rw compatibility. Fixed partly: both official templates are searched for unit files linked into /rw
   (`find /etc/systemd /usr/lib/systemd -lname '/rw/*'`). The reload runs before qubes-bind-dirs.service
   (After=qubes-mount-dirs.service), so it never loaded bind-dirs units; before 91d312a (January 2025) there was no
   reload. The one remaining case, a unit linked into /rw by hand, is the limitation sentence.
5. Release build vs main. Fixed: equivalence recorded (Neon non-blocking 1); the control is a clean rebuild of
   v4.3.48 with its commit recorded.

## GPT 6.3 Astra, non-blocking

- Keep the single line and the helpers: agreed.
- `exit 0` wording: fixed in the message (Neon 3).
- "Preferred by the maintainers": fixed in the plan to "I prefer option 2 because a boot test exercises systemd's
  own mount decisions"; no maintainer has reviewed #709.
- "every qube boot": fixed to "every boot of a qube with systemd".
- Terms in the plan: internal; public text says "an unmodified rebuild".
- Commit/PR placement and disclosure: agreed (FACTS.md).
- CI on both branches and counting reloads from qubes-mount-dirs separately: fixed in the plan; the count is the
  number of "Reload requested from client PID ... (unit qubes-mount-dirs.service)" lines, and the service result is
  checked first.

## Decision

Option 2: the one-line change, no test file, verified by live boots A, B and C on Fedora 44 and Debian 13 with the
installed package, the patched build and an unmodified rebuild, plus the scratch check above.
