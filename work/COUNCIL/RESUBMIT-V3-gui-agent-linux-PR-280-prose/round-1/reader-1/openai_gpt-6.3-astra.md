1. This reduces Xorg CPU use in Linux qubes by avoiding grant allocations for pixmaps the GUI domain never sees. GTK3 applications that repaint frequently can benefit substantially.

2. Users running applications that create many temporary pixmaps pay unnecessary CPU overhead because Xorg allocates, grants and revokes shared pages for every non-empty pixmap.

3. The driver keeps grant-backed storage for pixmaps marked `CREATE_PIXMAP_USAGE_BACKING_PIXMAP` and uses `fbCreatePixmap()` for everything else.

4. The GUI daemon only maps window pixmaps, and Composite already marks those with that usage flag. The driver can use the existing distinction without tracking pixmap lifetimes separately.

5. I’d check that every pixmap the GUI daemon can map carries that flag, including after window resizing and redirection changes. I’d also check that destruction handles both allocation paths correctly.

6. I’d skim the disclosure: “Written with AI assistance: an AI agent found the problem, Claude Opus 5.5 wrote the patch and this text and ran the tests on bare-metal Qubes OS 4.3.2, GPT 6.3 Astra reviewed the plan, patch and text, and none of it was checked by hand.”

7. Yes. I’d want to see how the CPU measurements were taken and whether the tests covered ordinary window display, resizing and repainting without rendering regressions.
