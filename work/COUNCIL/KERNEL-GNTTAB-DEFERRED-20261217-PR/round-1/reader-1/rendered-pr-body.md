Whonix disposables sometimes shut down without warning. Their console shows a warning in gnttab_handle_deferred(), then a panic because security-misc sets kernel.warn_limit=1. Debian and Fedora qubes log the same warning and keep running. Users have reported it on the forum since June 2026 with 6.18 kernels (https://forum.qubes-os.org/t/disp-vm-random-shutdown/42310), and again on 17 December with 7.3.9.

gnttab_add_deferred() counts a deferred grant only after it releases the list lock. The reclaim timer can free the entry before it's counted, see -1 and trigger a warning. Counting the grant under the lock closes that window. The patch description explains how the crash dumps match this race.

The bug came in with c04e9894846c ("xen: speed up grant-table reclaim", v6.5) and is still in mainline. I found no fix pending upstream. The patch applies to 6.18 (offset -1), but a backport needs another number because stable-6.18 already uses Patch41.

[collapsed: Testing and verification]

[collapsed: Before: unfixed, diagnostic delay, kernel.warn_limit=1]

[collapsed: After: fixed, same delay, kernel.warn_limit=1]

[collapsed: Warning counts, 20 ms delay, two caller qubes, 600 s each]

[collapsed: Normal use on the fix build]

Written with AI assistance: users reported the crash, Claude Opus 5.5 found the cause, wrote the patch and this text and tested it on a bare-metal Qubes OS 4.3.2 system, GPT 6.3 Astra reviewed the plan, the patch, the final tree and this text, and nothing was checked by hand.
