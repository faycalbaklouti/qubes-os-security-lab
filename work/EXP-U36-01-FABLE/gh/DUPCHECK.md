# Duplicate recheck (anonymous GitHub API, 2026-12-14T20:59:17.388Z)

Searches (files s1..s8 in gh/out): active_template; deferred template tag; anon-vm tag template running; "property-set:template" (org); active_template whonix (org); template change running qube tags policy; deferred template in:title (org); sdwdate-gui-client template (org).
Open PR lists read in full: QubesOS/qubes-core-admin (74 open), qubes-core-admin-addon-whonix (32, all states), qubes-core-admin-addon-kicksecure (3, all states).

Result: no issue or PR, open or closed, reports that the first template change of a running qube changes the Whonix or Kicksecure tags at once, or that handlers of property-set:template see the new template as active_template.

Related, not duplicates:
- QubesOS/qubes-issues#8070 (closed): the deferred template feature request.
- QubesOS/qubes-core-admin#870 (merged 2026-10-16): the feature. Review thread discussion_r4243553793 (marmarek): "maybe for now it's enough to ensure active_template is set before template?"
- QubesOS/qubes-core-admin-addon-whonix#31, QubesOS/qubes-core-admin-addon-kicksecure#3 (merged 2026-10-16, "Untested"): query active_template in the handlers.
- QubesOS/qubes-issues#11190 (closed): default kernelopts ignored active_template.
- QubesOS/qubes-issues#11182 (closed): named disposables left on the old root volume.
- QubesOS/qubes-issues#10645 (closed): add-ons needed a qubesd restart to tag qubes (reason for the property-set:template handlers).
- QubesOS/qubes-issues#10559 (closed): named disposables and the Kicksecure tag.
- QubesOS/qubes-issues#11372 (open, ours): preloaded disposables keep stale tags after template changes (other code path).
- QubesOS/qubes-issues#7276 (open): halted qube switched to a Whonix template (other case).
- QubesOS/qubes-manager#458, QubesOS/openqa-tests-qubesos#56 (open PRs by ben-grande): GUI and openQA support for deferred templates.

All items returned: openqa-tests-qubesos#56, qubes-core-admin#870, qubes-core-admin#913, qubes-core-admin-addon-kicksecure#1, qubes-core-admin-addon-kicksecure#2, qubes-core-admin-addon-kicksecure#3, qubes-core-admin-addon-whonix#30, qubes-core-admin-addon-whonix#31, qubes-core-admin-client#496, qubes-desktop-linux-manager#328, qubes-desktop-linux-menu#76, qubes-issues#10334, qubes-issues#1043, qubes-issues#10445, qubes-issues#10559, qubes-issues#10567, qubes-issues#10645, qubes-issues#11055, qubes-issues#11182, qubes-issues#11190, qubes-issues#11263, qubes-issues#11365, qubes-issues#11372, qubes-issues#1447, qubes-issues#1512, qubes-issues#1659, qubes-issues#1781, qubes-issues#1842, qubes-issues#1861, qubes-issues#1870, qubes-issues#1955, qubes-issues#2233, qubes-issues#3185, qubes-issues#3193, qubes-issues#3241, qubes-issues#3293, qubes-issues#3951, qubes-issues#4082, qubes-issues#4096, qubes-issues#4170, qubes-issues#4197, qubes-issues#4318, qubes-issues#4765, qubes-issues#5349, qubes-issues#5568, qubes-issues#5642, qubes-issues#6397, qubes-issues#6983, qubes-issues#7013, qubes-issues#7410, qubes-issues#7447, qubes-issues#7539, qubes-issues#7887, qubes-issues#8070, qubes-issues#8196, qubes-issues#858, qubes-issues#8823, qubes-issues#910, qubes-issues#953, qubes-issues#9754, qubes-manager#458, updates-status#6589, updates-status#6591, updates-status-devel#1468, updates-status-devel#1470, updates-status-devel#1487, updates-status-devel#1488, updates-status-devel#1508, updates-status-devel#1529, updates-status-devel#1550, updates-status-devel#1551, updates-status-devel#1554, updates-status-devel#1565, updates-status-devel#1566, updates-status-devel#1567, updates-status-devel#1571, updates-status-devel#1572, updates-status-devel#366, updates-status-devel#367, updates-status-devel#369
