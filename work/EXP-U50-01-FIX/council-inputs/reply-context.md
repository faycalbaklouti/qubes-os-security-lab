# Context for the reply (EXP-U50-01-FIX-reply)

Thread: QubesOS/qubes-issues#6768 "Forbid qube windows from overlaying trusted menus".

Our comment 7793523233 (17 Dec 03:04 UTC) reported that a qube's override-redirect popup can cover the dom0 qrexec confirmation prompt while the prompt keeps the focus, and offered two designs. One of them: "Instead, qrexec-policy-agent could restart its one-second wait whenever a qube window covers any part of the prompt."

marmarek's answer (comment 7802721912, 17 Dec 10:18 UTC), quoting that sentence: "If anything, this probably would be a better approach, as it kinda belongs to the protection the timer is already supposed to enforce (to ensure confirmation was intended to that prompt, not something else the user have just seen on the screen)."

Nothing was posted on the thread after his comment (checked 17 Dec about 14:35 UTC).

The reply goes out after the PR is open; PR_URL is replaced with its link then. The PR (QubesOS/qubes-core-qrexec) keeps OK and Enter disabled while a qube window outside a window manager frame, such as a popup, covers any part of the prompt, restarts the one-second wait once the window is gone, and leaves Cancel and Escape on the focus wait only. Its tests and the bare-metal run are in the PR.
