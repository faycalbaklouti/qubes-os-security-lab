# Facts for one comment on QubesOS/qubes-issues#11050

## The thread

- Issue #11050, "Duplicate lock/sleep between `xss-lock` and `xfce4-screensaver`", by bickelj, open, labelled
  "needs diagnosis" and "affects-4.3". After Lock Screen and logging back in, the session "sometimes resumes,
  sometimes requires a laptop close lid, followed by one or two entries of the passphrase, and other weird flashing
  of the desktop between the (dm and xfce) lockscreens". After Switch User the reporter had to "type a passphrase
  twice: once at the lightdm login screen and then once at the screensaver lockscreen". Running `pkill xss-lock`
  "helps greatly".
- Our earlier comment there (13 Dec, from the same account that posts this one) tested only whether the screen
  locks on sleep: with xss-lock running, turning off "Lock screen with system sleep" has no effect. It proposed
  dropping the xss-lock autostart and offered a PR. It also said: "I didn't test the lid, Switch User or the
  flashing described in the report."
- marmarek, the Qubes OS lead maintainer, answered it. His whole comment: "@faycalbaklouti the reported issue is
  not about inability to disable screen locking, but about having issues with unlocking it"
- He is right: the earlier test checked locking, not unlocking. Nobody has commented since. This comment answers
  him.

## The new test (everything here is on the proof page, linked as PROOF_URL)

- Qubes OS 4.3.2 with the default desktop settings, installed in a QEMU/KVM virtual machine, not on real
  hardware. The virtual machine has no lid switch and no real GPU; its display, keyboard and mouse are emulated.
- Four scenarios, each run with xss-lock running (as shipped) and with xss-lock stopped in the running session
  (like the `pkill xss-lock` workaround):
  1. Lock Screen from the user menu, then unlock.
  2. Lock Screen, then suspend, resume and unlock.
  3. Suspend from the unlocked desktop, then resume and unlock.
  4. Switch User, then log in at the lightdm greeter.
  With xss-lock running there were also quick runs of Lock Screen and Switch User: the passphrase went in as soon
  as the prompt showed, then the test waited 12 s for a second prompt.
- Each suspend was started with `systemctl suspend`, because there is no lid.
- Result: 28 counted runs, and every one asked for the passphrase exactly once, either at the xfce4-screensaver
  unlock dialog or, after Switch User, at the lightdm greeter. After the login at the greeter, xfce4-screensaver
  was already inactive, so no second prompt came. Stopping xss-lock changed nothing.
- Frames of the whole screen, taken three times a second after passphrase entries and after resumes, never show a
  switch between the lightdm greeter and the xfce4-screensaver lock screen. The quick runs had no frames, so say
  "after passphrase entries and resumes" rather than "after each passphrase entry".
- So the double prompt and the flashing didn't reproduce in this setup. Real hardware (a lid switch, a real GPU)
  and the reporter's own settings aren't covered.
- No cause for the reported problem was found, so there is nothing to propose and no PR to offer.
- Two runs are left out of the count because the test's own click left the user menu open, and an open menu delays
  the lock (the known #3898). That is on the proof page; the comment doesn't need it.

## What the comment must do

- One top-level comment. Answer marmarek's correction first: he is right, the earlier test checked locking on
  sleep, not unlocking.
- Then say in a few short sentences what this test covered and what it showed, that it didn't reproduce, and the
  one limitation (a virtual machine without a lid switch or real GPU).
- Link the proof page with the exact placeholder PROOF_URL, which is replaced with the real link before posting.
- Stop there. Don't add a disclosure line; it is added after you finish.

## Leave out

How the test was driven (scripts, QMP, frame labels, frame counts), xss-lock internals, KSM, package versions
beyond the release, lab or host names, the word "nested", the two left-out runs and #3898, questions or offers to
the reporter, thanks, and any apology beyond one plain admission.

## An earlier draft (facts only)

Its author model can't be confirmed, so write every sentence anew and copy none of its wording. It also mentions
screenshots, but the proof page has logs and frame labels, not screenshots.

> I misread the report: my test above only checked whether the screen locks on sleep.
>
> I couldn't reproduce the double prompt or the flashing on Qubes OS 4.3.2 with the default desktop settings. It
> ran in a QEMU/KVM virtual machine, which has no lid switch or real GPU. I tested four cases, each with `xss-lock`
> running and with it stopped. The cases were locking the screen from the user menu, locking it and then
> suspending, suspending from the unlocked desktop, and using Switch User. I started each suspend with
> `systemctl suspend`. Unlocking asked for the passphrase once each time, and the session then went straight back
> to the desktop. After Switch User, logging in at the lightdm greeter also unlocked xfce4-screensaver. I took
> screenshots about three times a second after each passphrase entry and each resume, and none showed a switch
> between the two lock screens.
>
> Logs and screenshots: PROOF_URL
