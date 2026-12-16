1. This is about preventing changes to the override-redirect flag on a window already managed by the window manager. The title marks it as a high-priority security fix.

2. Not stated.

3. It prevents changes to override-redirect on a managed window.

4. Not stated.

5. Can an untrusted qube change the flag after the window manager takes control? What security guarantee does that break? Does the fix preserve legitimate override-redirect windows such as menus and tooltips?

6. None. Only the title was visible.

7. Yes. I'd want to see the security impact before the fix and whether normal window management still works afterward. No “Testing and verification” section was visible.
