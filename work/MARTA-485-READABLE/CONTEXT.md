# Context for the critic: QubesOS/qubes-manager#485 description rewrite

## What a maintainer asked

marmarta (maintainer of qubes-manager), comment on QubesOS/qubes-manager#485, 15 Dec 2026 16:22 UTC:

> please do not leave whole dissertations here. rewrite this in a human-readable way, ideally with an actual person.

The account owner decided on 15 Dec: "Goal is that marta can read things fine even if you generate them entirely". So the text is AI-written and disclosed; the bar is that Marta reads it easily.

## The task's fixed limits (from the orchestrator's brief)

- Description rewrite only: the code, the commit and the title (`Fix crash when a thread finishes during a message box [bug:mid]`) stay as they are.
- Visible description: two to four short sentences in plain words, no headings, no lists. What goes wrong for the user and when, then what the change does. Why this approach only where Marta would otherwise ask. Start from the commit message and change as little as possible.
- Then the bold `Testing and verification` fold: three to five plain sentences on where it ran, before and after, the normal use checked, what wasn't tested, and the proof link.
- "Keep the existing plain trace folds below it unchanged, unless they repeat the Testing fold word for word." (The four folds are verbatim traces that a judge matched line by line against the published proof logs.)
- Then the trailer: the `Fixes` line, the `Models used:` line, and `Written with AI assistance.`
- No separate comment: the edited description is the answer to her request.

## The commit message (head 1ad8f72, unchanged)

```
Fix crash when a thread finishes during a message box

clear_threads() removed a finished thread from threads_list only
after its message box was closed. QMessageBox runs a nested event
loop, so when another thread finished while the box was open,
clear_threads() ran again, found the same thread still in the list,
showed its message a second time and removed it. Closing the first
box then raised "ValueError: list.remove(x): x not in list", and
Qube Manager aborted.

Remove the thread from the list before showing its message. Qube
Settings has the same code, so change it there too.

Fixes QubesOS/qubes-issues#10996
```

## The issue (QubesOS/qubes-issues#10996, reported by a user, dimlev)

Title: "qubes-manager crashes after dismissing "Error starting Qube" dialog when restarting multiple VMs". Expected: "To show an error message and continue without crashing." Actual: "Shows same error message multiple times and then crashes." Its Additional information proposes exactly this fix: "In both `qube_manager.py` and `settings.py`, move `self.threads_list.remove(thread)` before the `QMessageBox` call." A commenter (Jayant-kernel, 22 Sep) offered the same approach and asked for a go-ahead; no maintainer answered and no other PR exists.

## Models record for the trailer

Attribution record for this PR: patch, verification, review (the judge that opened it) and the current text by Claude Opus 5.5; the finding is a user report. Shape review of the unchanged tree on 15 Dec: GPT 6.3 Astra and Gemini 4 Neon (ship), plus Claude Opus 5.5 as an extra read. This rewrite: text by Claude Opus 5.5, critiqued by this council.
