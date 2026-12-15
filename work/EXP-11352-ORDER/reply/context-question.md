Question being answered: ryrona2 on QubesOS/qubes-issues#11352, 2026-12-14T05:12:37Z (https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7688352715):

I guess the important thing to check is that leaks cannot happen during sys-firewall start-up and shutdown. Ie that the firewall service really is started before any follow-up qube is, and that all qubes using sys-firewall are fully shut down before this service stops, even in corner-cases.

If it is leak safe, whether it is fail open or closed does not really matter, even if fail closed sounds safer in case of regression in above shutdown sequence.

Other thread facts: the reporter emanruse wrote at 07:30Z "I refuse to discuss anything with machines or with people who are unable to provide meaningful replies without their help." Our comment 7695607994 (below in context-original.md) is still the last comment on the thread (checked 13:57Z); nobody quoted or answered it.
