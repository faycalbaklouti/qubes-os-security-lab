# Context for the council: ENTRY-XEN-F02 (sources quoted exactly)

## Routing verdict (PRIORITY-ENTRY-XEN-F02-20261217, Gemini 4 Neon), STATUS line
done: kind=sec:low owner=xen route=a template=none | Upstream Xen 4.22.0/4.22.1 (commit 258263a4fb + WATCHDEPTH) makes C xenstored @releaseDomain world-readable and leaks unrelated dying domids across domains in violation of XSA-115 and its own cover-letter rationale, so report patchlessly to security@xenproject.org alone first and escalate to QubesOS/qubes-issues only if upstream confirms wontfix.

From its SUMMARY.md: "their stated security rationale assumed guests would NOT learn specific domids — an assumption directly broken by 8032c10dbb (WATCHDEPTH) + 258263a4fb" and "a Claude or GPT lane must independently confirm the technical facts (including the msg209434.html vs WATCHDEPTH contradiction ...) before submission". Conditional rule: "If security@xenproject.org replies that 258263a4fb + WATCHDEPTH exposing unrelated <domid>s is intended upstream behavior and will not be restricted ... then open a concise [sec:low] issue on QubesOS/qubes-issues".

## Cover letter of the introducing series, v2 (https://lists.xenproject.org/archives/html/xen-devel/2026-04/msg01410.html; v1 msg01163 has the same text)
"This series is fixing this problem by the following means:
- In order to allow guests to know that a Xenstore entry permission might have gone stale, allow unprivileged guests to receive @releaseDomain watch events. This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing.
- When a domain is removed, remove all permissions relating to this domain from all Xenstore entries.
Note that this issue was discussed by the Xen security team and we decided not to issue an XSA, as there are no known use cases where one unprivileged guest would grant access to its Xenstore nodes to more than one other unprivileged guests.
We decided to delay this patch series until the watch depth feature has been committed, as with that feature available it is now possible for a guest to handle the death of a specific domain in a sane way."

## Watch depth series, patch 7/9 (msg00981), "tools/xenstored: expand special watch handling with depth feature"
"With XENSTORE_SERVER_FEATURE_WATCHDEPTH available, special watch handling needs to be extended:
- when a special watch is set with depth = 1, the domid is added to the watch event
- it is possible to watch for @releaseDomain/<domid>"
Its v2 cover letter (msg00975) lists as a possible user: "xl/libxl: use domid information for the special @introduceDomain and @releaseDomain watches, which will be available when using depth = 1".

## XSA-115 fix, commit 190ddd3403 (2020-12-15), "tools/xenstore: allow special watches for privileged callers only"
"The special watches "@introduceDomain" and "@releaseDomain" should be allowed for privileged callers only, as they allow to gain information about presence of other guests on the host. So send watch events for those watches via privileged connections only. ... This is part of XSA-115."

## Qubes records
- https://www.qubes-os.org/security/xsa/ row: "2020-12-15 XSA-115 Yes | QSB-063".
- QSB-063 Impact for XSA-115 quotes the Xen Security Team: "A guest administrator can observe non-sensitive domain and device lifecycle events relating to other guests. This information allows some insight into overall system configuration ... There is not believed to be exposure of sensitive data."
- marmarek closing QubesOS/qubes-vmm-xen#229 (11 Dec 2026): "We don't support xenstore live update, and relevant XSA (and other) patches are pulled via point releases (on devel version, which doesn't have full security support)."
- qubes-vmm-xen main (R4.4, xen 4.22.0): no patch touches tools/xenstored; "%define build_ocaml 0".

## Source (RELEASE-4.22.0; identical core.c in 4.22.1)
- core.c 2331-2334 and 2347-2348: @releaseDomain gets { priv_domid, XS_PERM_NONE }, { DOMID_ANY, XS_PERM_READ }. RELEASE-4.19.6 core.c 2320: manual_node("@releaseDomain", NULL) (dom0 only).
- domain.c 46-48 and 884: WATCHDEPTH is in the default feature set of every new domain. domain.c 713-714 (do_check_domain, at shutdown) and 685 (destroy_domain) fire @releaseDomain/<domid>.
- docs/misc/xenstore.txt 280-281: "<wspecial> events are sent to privileged callers or explicitly via SET_PERMS enabled domains only."
- Linux xenbus_dev_frontend.c xenbus_write_watch() passes only path and token, so user space in a qube can't send a depth; exact @releaseDomain/<domid> watches work.

## Live evidence (published in the proof folder)
R4.4 (Qubes release 4.4.1 (Rdevel), xen 4.22.0-1.18, nested VM):
  dom0 XS_GET_PERMS(@releaseDomain): (3, b'n0\x00r32757\x00')
  WATCH_DOMID=8 VICTIM_DOMID=9 PREDICT_NEXT=10,11
  2026-12-17T21:37:43Z [EVENT] type=15 rid=0 body=@releaseDomain/9|tok_exact_9|
  2026-12-17T21:38:17Z [EVENT] type=15 rid=0 body=@releaseDomain/10|tok_exact_10|
  dom0 XS_SET_PERMS(@releaseDomain, n0): (14, b'OK\x00')
  VAULT2_DOMID=11  (then: no event for domid 11)
  Regression check untrusted qrexec/vchan: untrusted-vchan-ok
R4.3.2 bare metal (Xen 4.19.6-9): dom0 XS_GET_PERMS(@releaseDomain): (3, b'n0\x00'); guest get_perms EACCES; no [EVENT] after the victim's shutdown.
Both drivers start the watcher with `qvm-run --pass-io -u root`; /dev/xen/xenbus in the qube is crw-rw---- root qubes.
