# Disposable made during a pending template change of its disposable template breaks the next qubesd start (R4.4)

When a disposable template runs and its template is changed, the next disposable made from it gets the old TemplateVM as its own active template. That disposable fails to start, stays in `qubes.xml`, and the next qubesd start fails until the entry is fixed by hand. It needs R4.4 and an administrator's template change on the running disposable template. After that, any qube's allowed `@dispvm` call can trigger it on a system with preloaded disposables.

How to see it, on an R4.4 development build (`qubes-core-dom0` 4.4.1-1.99):

1. Create a disposable template on `fedora-44-xfce` and start it.
2. Change its template to `debian-13-xfce` while it runs.
3. Run `qvm-run --dispvm=<it> true` in dom0, then `systemctl restart qubesd`.

What this run saw: the start failed with `AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'`. The disposable stayed in `qubes.xml` with the TemplateVM as its active template. qubesd then hit its restart limit with `QubesPropertyValueError` until that property was removed. The preload refill path failed the same way, and each path was tested on its own.

Cause: a new disposable copies the explicitly set properties of its disposable template that are marked for cloning. The active template is one of them. A test-only `clone=False` on both `active_template` definitions removed the failure and kept qubesd restartable. The revert brought it back. With that change, the new disposable boots the deferred template's root, which is a design question for the maintainer.

Not filed upstream: a reliability bug found by code analysis with no user report (user decision of 14 Dec). Logs: LOGS_URL (logs 30 to 36).

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
