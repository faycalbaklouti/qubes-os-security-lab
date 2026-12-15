# PLAN: one reply on QubesOS/qubes-issues#11050 (item T11050-UNLOCK-reply)

## Problem
On 13 Dec we commented on #11050 with a test of whether the screen locks on sleep. marmarek answered within 20
minutes: "the reported issue is not about inability to disable screen locking, but about having issues with
unlocking it". We owe him one short reply that admits the misread and, if it helps, gives the unlock test result.

## Thread state (re-read 15 Dec 13:4x UTC)
Reporter bickelj (Aug 2026, labels P: default, needs diagnosis, affects-4.3). Two comments: ours, then marmarek's.
No other diagnosis, reply or PR since. Our only queued item is the held CT-20261214 (superseded by this one).

## What the test showed (proof folder, nested Qubes OS 4.3.2 VM, xfce4-screensaver 4.18.4, xss-lock 0.3.0)
- Scenarios as in the report: Lock Screen then unlock; Lock Screen, suspend, resume, unlock; suspend from an
  unlocked desktop; Switch User and back; plus Lock Screen and Switch User unlocked within about 4 s.
  With xss-lock running and with it stopped; at least two valid runs per scenario and setting (table on the
  proof page). Each run asked for the passphrase once: at the xfce4-screensaver dialog, or at the lightdm
  greeter after Switch User (logging in there also unlocked the session, no second prompt).
- The unlock problem did not reproduce. The xflock4 trace shows every call took the xfce4-screensaver branch
  and returned 0 (no fall-through to another locker).
- xss-lock requests another lock about 5 s after each lock (xfce4-screensaver's DPMS standby counts as a
  forced screensaver activation); the screen was already locked each time.
- One run went wrong because the test's click left a panel menu open: the lock was delayed until the menu
  closed. That is the known #3898 ("Open menus prevent screen lock"), unrelated to the report.
- Not covered: real hardware (lid switch, real GPU and VT switching), the reporter's own settings.

## Options
A. Acknowledgment only (the fallback facts): sorry, the test above checked locking, not unlocking.
B. Acknowledgment plus the result in two sentences: what was tried, with and without xss-lock, one passphrase
   each time, so not reproduced in a VM; what the VM lacks (lid switch, real GPU); proof link.
C. B plus mechanism detail: the extra xss-lock lock 5 s after each lock, and the #3898 menu case.

## Trade-offs
A is the smallest, but leaves the reported unlock problem untested, and "needs diagnosis" gets nothing. B gives a negative result that saves others from repeating the VM test, at about 60 words. C answers
the issue title's theory (the duplicate lock) but adds a mechanism nobody asked about and a side issue (#3898)
that raises questions the reply doesn't answer; both belong on the proof page.

## Maintainers' preference (evidence)
- Replies maintainers approve have a median of 13 words; one reference, no recap (qubes-description-quality
  D5.1, PR study). marmarek's own reply here is one sentence.
- ISSUE-FIX-RULES: a reply with a reproduction result only if it clearly helps maintainers; the orchestrator:
  if the problem does not reproduce, a short acknowledgment that our earlier test checked the wrong thing.
- marmarek corrected the subject, not the length, so the reply should answer his point first.

## Choice (before council)
B, short: correction first ("I misread the report", no apology sentence: D1.5), then one or two sentences of
result and limits (the double prompt not reproduced in a VM without lid switch or real GPU), one proof
permalink, and `Written with AI assistance (<steps and models from the lane records>)` last. No question to the
reporter and no PR offer: no cause was established.

## Council round 1, attempt 1 (14:15-14:30 UTC)
GPT 6.3 Astra: B, no blocking points; its wording points are taken above (round-1/RESPONSES.md). Both Gemini
critics ended without text, so the round was incomplete and runs again on this revision.
