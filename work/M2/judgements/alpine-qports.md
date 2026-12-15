# Judgement: followups/alpine-qports.txt (reply to <179706235706.2821853.11098308739323581918@proton.me>)

Reader: Antoine Martin, who got 4 qports patches + 1 builder patch. What he needs first: which patches to drop or
replace, and why, before any setup detail.

Good as drafted: per-patch sections with verbatim before/after lines (git refs, qrexec log, mounts); 2/4 failure
reasons are concrete; honest not-tested line.

Changes:
1. Opening: "it changes what I'd ask you to take" is vague. Lead with the two things the first mail got wrong (2/4
   doesn't make the firewall role work and doesn't even pass abuild verify; 3/4's BusyBox-sed reason is false), then
   what holds (1/4, builder), then what v2 is (3/4, message only, same code). Also correct the first mail's "no
   Alpine qube was booted, no template built" scope, which is now out of date.
2. Mount lines: the draft trimmed "nr_inodes=43584" from the /dev/shm line and showed only 2 of 4 "before" lines. Use
   the verbatim lines from the logs for both sides.
3. abuild verify: the failing line wasn't in any published log. Reran it (qports main b4549947 + 2/4, alpine:3.25):
   same FAILED line; hashes are right but sha512sums= lists dnat-to-ns and setupip in the opposite order to source=.
   Log added to the proof (tracker 6cc675d). Reword the bullet to that observed fact instead of a claim about abuild
   internals.
4. Say the test base was r4.3 while the mail was against main (the 3/4 code is the same; the r4.3 copy of v2 is in
   the proof folder).
5. Not-tested: add that the stock builder's http + --allow-untrusted was not attacked live (from the source only).
6. Proof link: README permalink at tracker 6cc675d. Wrap prose at 72 columns; verbatim log lines kept whole.
