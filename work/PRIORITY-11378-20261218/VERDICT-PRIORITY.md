MODEL: ai-gateway/gemini/gemini-4-neon (xhigh)
KIND: bug
PRIORITY: low
RETAG: yes
NEW_TAG: [bug:low]

Kind stays bug rather than sec because no data leaks, no access is granted, and qrexec fails closed with the bad file and line logged in dom0. Only a qube already trusted with wildcard registration can trigger the parse error, and the live run only showed calls from that backend failing. The 18 Dec live check on Qubes OS 4.3.2 (qubes-core-qrexec-dom0 4.3.15) proved that the documented one-service rule refuses a service name containing '+' before the handler runs. Reaching the bug requires an off-by-default wildcard rule (or legacy 4.0 file) that marmarek called unsafe in itself, and removing one line in dom0 restores qrexec. Because of that unsafe precondition and trivial recovery, priority is low, so both QubesOS/qubes-issues#11378 and QubesOS/qubes-core-qrexec#262 should retag from [bug:mid] to [bug:low].

Disposition: keep QubesOS/qubes-core-qrexec#262 open as [bug:low] since marmarek agreed it sounds like a bug, leave #11378's quoted body unchanged, and reply briefly on #11378 agreeing on the unsafe wildcard, reporting the one-service check, and leaving #262's merge or closure and any label change to maintainers.
