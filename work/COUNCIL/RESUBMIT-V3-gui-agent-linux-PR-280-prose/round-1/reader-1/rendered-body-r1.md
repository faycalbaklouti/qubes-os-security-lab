In a Linux qube, the dummyqbs driver backs every non-empty pixmap with grant pages shared with the GUI domain. Most pixmaps never leave the qube. GTK3 can create a temporary pixmap for each repaint, so Xorg keeps allocating, granting and revoking pages that nobody maps.

The GUI daemon only maps window pixmaps, and Composite allocates those with `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`. Use `fbCreatePixmap()` for all other pixmaps, as for empty ones. 

For a GTK3 window repainting 30 times per second, the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13. Savings depend on how many temporary pixmaps the application creates.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: an AI agent found the problem, Claude Opus 5.5 wrote the patch and this text and ran the tests on bare-metal Qubes OS 4.3.2, GPT 6.3 Astra reviewed the plan, patch and text, and none of it was checked by hand.
