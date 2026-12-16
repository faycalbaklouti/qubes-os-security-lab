# Context for the plan round: arkenoi/qubes-win-idd-driver#11

Current main: 8f8725a583cc19636a9bf73dbb801a624af2e2f0. The PR's base 6fc67415 is 219 commits older; none touches these files.

## The open PR's diff (written by another model; to be rewritten)
```diff
diff --git a/dom0/12-install-policy-tagged.sh b/dom0/12-install-policy-tagged.sh
index b2d76de3..fe13f041 100644
--- a/dom0/12-install-policy-tagged.sh
+++ b/dom0/12-install-policy-tagged.sh
@@ -59,12 +59,15 @@ admin.vm.property.Set *  $DEV  @tag:win-idd-testbed  allow target=dom0
 admin.vm.Console      *  @adminvm  @tag:win-idd-testbed  allow target=dom0
 admin.vm.Console      *  $DEV      @tag:win-idd-testbed  allow target=dom0
 
-# Let the dev qube tag/untag qubes itself, so a newly created test qube can be
-# admitted to the testbed without another dom0 visit. Deliberately NOT restricted
-# to the tag (a qube cannot yet carry the tag it is about to be given).
-admin.vm.tag.Set      *  $DEV  @anyvm  allow target=dom0
-admin.vm.tag.Remove   *  $DEV  @anyvm  allow target=dom0
-admin.vm.tag.List     *  $DEV  @anyvm  allow target=dom0
+# Let the dev qube admit the qubes IT CREATED to the testbed without another dom0 visit.
+# Qubes tags those created-by-$DEV, a tag no qube can set. Every rule above and every
+# local.Win* service is gated on win-idd-testbed, so letting $DEV set that tag on any qube
+# would give it VMShell and property.Set on every qube. Tag other qubes from dom0 with
+# this script's arguments.
+admin.vm.tag.Set      +win-idd-testbed  $DEV  @tag:created-by-$DEV  allow target=dom0
+admin.vm.tag.Remove   +win-idd-testbed  $DEV  @tag:win-idd-testbed  allow target=dom0
+admin.vm.tag.List     *                 $DEV  @tag:created-by-$DEV  allow target=dom0
+admin.vm.tag.List     *                 $DEV  @tag:win-idd-testbed  allow target=dom0
 
 # dom0 helper services already installed by 04/07/10-install-*.sh. The services
 # themselves resolve their target from the qrexec argument, so a tag-scoped rule
diff --git a/dom0/15-install-window-screenshot-service.sh b/dom0/15-install-window-screenshot-service.sh
index 742ab9c9..8f0d9f0f 100755
--- a/dom0/15-install-window-screenshot-service.sh
+++ b/dom0/15-install-window-screenshot-service.sh
@@ -25,12 +25,9 @@
 # window's on-screen rectangle, records which rule matched each capture, and on no-match prints
 # WHICH failure mode occurred instead of returning an empty tar for the next reader to misdiagnose.
 #
-# UNVERIFIED, and deliberately marked as such: the title fallback below covers the case where a
-# qube's window carries no _QUBES_VMNAME at all. That case is plausible but has NOT been observed
-# here — every window actually examined had the property. The fallback is therefore written to be
-# harmless if the case never occurs (it runs only when the trusted rule matched nothing, and only
-# over windows with no owner property), and its use is recorded in the manifest so a reader can
-# see a heuristic match for what it is. Do not cite it as evidence of anything.
+# There is no title fallback. A window with no _QUBES_VMNAME is a dom0 window (qubes-guid sets
+# the property on every window it creates), so matching such windows by title captured dom0's
+# own windows whenever a halted tagged qube's name appeared in their title.
 #
 # local.WinFullScreen remains justified for exactly two things and should be used for nothing
 # else: override-redirect windows (menus/tooltips, absent from _NET_CLIENT_LIST) and dom0-side
@@ -38,11 +35,8 @@
 #
 # SECURITY
 # Target is the qrexec +argument, gated by the win-idd-testbed tag (dom0-set, unforgeable from a
-# VM) — same gate as 04. Window selection prefers _QUBES_VMNAME, which the gui-daemon sets and
-# the guest cannot influence. The title fallback is used ONLY when _QUBES_VMNAME matched nothing
-# at all, is restricted to windows whose _QUBES_VMNAME is ABSENT (never one owned by a different
-# qube), and every captured window is recorded in a manifest with the rule that matched it, so a
-# reader can tell a trusted match from a heuristic one instead of having to assume.
+# VM) — same gate as 04. Windows are selected only by _QUBES_VMNAME, which the gui-daemon sets
+# and the guest cannot influence, and every captured window is recorded in a manifest.
 #
 # Remove when finished:
 #   sudo rm /etc/qubes-rpc/local.WinWindowShot /etc/qubes/policy.d/30-win-idd-windowshot.policy
@@ -172,23 +166,14 @@ for wid in $clients; do
     capture "$wid" "_QUBES_VMNAME"
 done
 
-# Pass 2 — ONLY if pass 1 found nothing: the agent-less guest (Automatic Repair / boot / wedged).
-# Restricted to windows with NO _QUBES_VMNAME at all, so a window belonging to another qube can
-# never be selected here no matter what its title says.
-if [ "$i" -eq 0 ]; then
-    for wid in $clients; do
-        [ -z "$(owner_of "$wid")" ] || continue
-        case "$(title_of "$wid" | tr '\n' ' ')" in
-            *"$VM"*) capture "$wid" "title-fallback(no _QUBES_VMNAME)" ;;
-        esac
-    done
-fi
-
+# Windows with no _QUBES_VMNAME belong to dom0 itself (qubes-guid sets _QUBES_VMNAME on every
+# guest and stubdomain window at creation time), so never fall back to matching WM_NAME on
+# ownerless windows: a halted testbed VM named e.g. "Terminal" would match dom0 windows.
 if [ "$i" -eq 0 ]; then
     # Distinguish the failure modes instead of returning an empty tar that reads as "no windows".
     echo "no window found for '$VM'." >&2
-    echo "  scanned=$scanned managed windows; none had _QUBES_VMNAME=$VM and none untitled-owner" >&2
-    echo "  window mentioned '$VM'. The qube is probably not running, or is running with no" >&2
+    echo "  scanned=$scanned managed windows; none had _QUBES_VMNAME=$VM." >&2
+    echo "  The qube is probably not running, or is running with no" >&2
     echo "  display at all. This is NOT the same as 'the guest has no gui-agent'." >&2
     exit 1
 fi
diff --git a/mgmt/10-win-idd-all.policy b/mgmt/10-win-idd-all.policy
index f7b8a92d..7528caf0 100644
--- a/mgmt/10-win-idd-all.policy
+++ b/mgmt/10-win-idd-all.policy
@@ -97,9 +97,10 @@ admin.vm.tag.Get                     *  win-idd-mgmt  @tag:qwt-bench
 admin.vm.tag.List                    *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
 admin.vm.tag.List                    *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
 admin.vm.tag.List                    *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
-admin.vm.tag.Set                     *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
-admin.vm.tag.Set                     *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
-admin.vm.tag.Set                     *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
+# Only the testbed tag, and only on qubes this qube created: every grant in this file is
+# keyed on these tags, so setting them (or any tag another policy trusts) on other qubes
+# would extend all of it to them.
+admin.vm.tag.Set                     +win-idd-testbed  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
 admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
 admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
 admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
@@ -193,10 +194,6 @@ admin.vm.firewall.Reload             *  win-idd-mgmt  @tag:qwt-bench
 admin.Events                         *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
 admin.Events                         *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
 admin.Events                         *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
-admin.vm.tag.Set                     *  win-idd-mgmt  @anyvm                        allow target=dom0
-admin.vm.tag.Remove                  *  win-idd-mgmt  @anyvm                        allow target=dom0
-admin.vm.tag.List                    *  win-idd-mgmt  @anyvm                        allow target=dom0
-admin.vm.tag.Get                     *  win-idd-mgmt  @anyvm                        allow target=dom0
 
 ## ===== the loop devices this qube exports (answer stick / install ISO) =====
 admin.vm.device.block.Available      *  win-idd-mgmt  win-idd-mgmt  allow target=dom0
```

## dom0/12-install-policy-tagged.sh on main, lines 1-25 and 59-70
```
#!/bin/bash
# Run IN DOM0. Tag-based replacement for 03-install-policy.sh's per-NAME rules.
#
# WHY: every test qube so far was granted by name (win-idd-test), so a newly created
# qube (win10-fresh, win11-fresh, any future one) silently has NO qrexec access from
# the dev qube - qtest run/push simply fail. Tag-based rules fix that once.
#
# Grants <dev-qube> control over every qube tagged `win-idd-testbed`, and lets it
# TAG qubes itself (admin.vm.tag.Set) so new test qubes need no dom0 round trip.
# Everything stays scoped to that tag: untagged qubes are unaffected.
#
# Usage: sudo ./12-install-policy-tagged.sh <dev-qube> [qube-to-tag ...]
#   e.g. sudo ./12-install-policy-tagged.sh win-idd-mgmt win-idd-test win10-fresh win11-fresh
set -euo pipefail

DEV="${1:?usage: $0 <dev-qube> [qube-to-tag ...]}"
shift || true
POLICY=/etc/qubes/policy.d/29-win-idd-testbed.policy   # 29 = before the name-based 30-*

cat > "$POLICY" <<EOF
# Tag-based testbed access for the qubes-win-idd kit. Installed by
# dom0/12-install-policy-tagged.sh. Scope: qubes tagged win-idd-testbed only.
qubes.VMShell         *  $DEV  @tag:win-idd-testbed  allow
qubes.VMExec          *  $DEV  @tag:win-idd-testbed  allow
qubes.Filecopy        *  $DEV  @tag:win-idd-testbed  allow
...
admin.vm.Console      *  @adminvm  @tag:win-idd-testbed  allow target=dom0
admin.vm.Console      *  $DEV      @tag:win-idd-testbed  allow target=dom0

# Let the dev qube tag/untag qubes itself, so a newly created test qube can be
# admitted to the testbed without another dom0 visit. Deliberately NOT restricted
# to the tag (a qube cannot yet carry the tag it is about to be given).
admin.vm.tag.Set      *  $DEV  @anyvm  allow target=dom0
admin.vm.tag.Remove   *  $DEV  @anyvm  allow target=dom0
admin.vm.tag.List     *  $DEV  @anyvm  allow target=dom0

# dom0 helper services already installed by 04/07/10-install-*.sh. The services
# themselves resolve their target from the qrexec argument, so a tag-scoped rule
```

## mgmt/10-win-idd-all.policy on main, lines 19-28, 94-105, 193-200
```
#
# Scope: source is always win-idd-mgmt. Destinations are only the test guests (by either
# tag they carry), win-idd-mgmt itself (to enumerate the loop devices it exports), and dom0
# (calls with no target VM). Nothing else on the system is touched.
#
# NOT granted, deliberately: admin.property.Set (global defaults), admin.pool.Add/.Remove
# (storage pools), admin.backup.* .

## ===== admin API on the test guests (both tags; new/cloned VMs get created-by-* automatically) =====
admin.vm.CurrentState                *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
...
admin.vm.tag.Get                     *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
admin.vm.tag.Get                     *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
admin.vm.tag.Get                     *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
admin.vm.tag.List                    *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
admin.vm.tag.List                    *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
admin.vm.tag.List                    *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
admin.vm.tag.Set                     *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
admin.vm.tag.Set                     *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
admin.vm.tag.Set                     *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
admin.vm.tag.Remove                  *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
...
admin.Events                         *  win-idd-mgmt  @tag:created-by-win-idd-mgmt  allow target=dom0
admin.Events                         *  win-idd-mgmt  @tag:win-idd-testbed          allow target=dom0
admin.Events                         *  win-idd-mgmt  @tag:qwt-bench                 allow target=dom0
admin.vm.tag.Set                     *  win-idd-mgmt  @anyvm                        allow target=dom0
admin.vm.tag.Remove                  *  win-idd-mgmt  @anyvm                        allow target=dom0
admin.vm.tag.List                    *  win-idd-mgmt  @anyvm                        allow target=dom0
admin.vm.tag.Get                     *  win-idd-mgmt  @anyvm                        allow target=dom0

```

## dom0/15-install-window-screenshot-service.sh on main, lines 28-46 and 166-195
```
# UNVERIFIED, and deliberately marked as such: the title fallback below covers the case where a
# qube's window carries no _QUBES_VMNAME at all. That case is plausible but has NOT been observed
# here — every window actually examined had the property. The fallback is therefore written to be
# harmless if the case never occurs (it runs only when the trusted rule matched nothing, and only
# over windows with no owner property), and its use is recorded in the manifest so a reader can
# see a heuristic match for what it is. Do not cite it as evidence of anything.
#
# local.WinFullScreen remains justified for exactly two things and should be used for nothing
# else: override-redirect windows (menus/tooltips, absent from _NET_CLIENT_LIST) and dom0-side
# rendering defects that are only visible in the composited desktop.
#
# SECURITY
# Target is the qrexec +argument, gated by the win-idd-testbed tag (dom0-set, unforgeable from a
# VM) — same gate as 04. Window selection prefers _QUBES_VMNAME, which the gui-daemon sets and
# the guest cannot influence. The title fallback is used ONLY when _QUBES_VMNAME matched nothing
# at all, is restricted to windows whose _QUBES_VMNAME is ABSENT (never one owned by a different
# qube), and every captured window is recorded in a manifest with the rule that matched it, so a
# reader can tell a trusted match from a heuristic one instead of having to assume.
#
...
}

# Pass 1 — the trusted rule.
for wid in $clients; do
    scanned=$((scanned+1))
    [ "$(owner_of "$wid")" = "$VM" ] || continue
    capture "$wid" "_QUBES_VMNAME"
done

# Pass 2 — ONLY if pass 1 found nothing: the agent-less guest (Automatic Repair / boot / wedged).
# Restricted to windows with NO _QUBES_VMNAME at all, so a window belonging to another qube can
# never be selected here no matter what its title says.
if [ "$i" -eq 0 ]; then
    for wid in $clients; do
        [ -z "$(owner_of "$wid")" ] || continue
        case "$(title_of "$wid" | tr '\n' ' ')" in
            *"$VM"*) capture "$wid" "title-fallback(no _QUBES_VMNAME)" ;;
        esac
    done
fi

if [ "$i" -eq 0 ]; then
    # Distinguish the failure modes instead of returning an empty tar that reads as "no windows".
    echo "no window found for '$VM'." >&2
    echo "  scanned=$scanned managed windows; none had _QUBES_VMNAME=$VM and none untitled-owner" >&2
    echo "  window mentioned '$VM'. The qube is probably not running, or is running with no" >&2
    echo "  display at all. This is NOT the same as 'the guest has no gui-agent'." >&2
    exit 1
fi
tar -C "$TMP" -cf - .
```

## mgmt/harness/quick-upgrade.sh on main, lines 466-473 (added 12 Dec, after the PR was opened)
```
case "$gclass" in StandaloneVM|TemplateVM) ;; *) finish 1 "TERMINAL: golden $GOLDEN has class '$gclass' - only StandaloneVM or TemplateVM goldens can be recreated here" ;; esac
qvm-create --class "$gclass" --label red --property virt_mode=hvm --property kernel='' "$SUBJECT" \
  || finish 1 "TERMINAL: could not create $SUBJECT ($gclass)"
qvm-tags "$SUBJECT" add win-idd-testbed || finish 1 "TERMINAL: could not tag $SUBJECT"
# A SHORT-CYCLE SUBJECT, said at creation, so rig-cleanup.sh reclaims it even as a TemplateVM, which it otherwise protects
# by class (27 such templates piled up by 2026-12-12). A subject that becomes a KEEPER (owner data, a specimen) must lose
# it at once: `qvm-tags <vm> del win-idd-subject` - win11de-off1 was made here and now holds the owner's sign-in.
qvm-tags "$SUBJECT" add win-idd-subject || finish 1 "TERMINAL: could not tag $SUBJECT as a subject"
```

## Facts checked in other repositories
- qubes-gui-daemon gui-daemon/xside.c mkwindow(), line 431: XChangeProperty(..., g->qubes_vmname, ...) on every window it creates for a qube.
- qubes-core-admin qubes/ext/admin.py: PROTECTED_TAG_PREFIXES = (created-by-, guivm-, audiovm-, relayvm-); tag.Set/Remove of those is refused for every caller except dom0.
- qubes-core-admin qubes/api/admin.py: admin.vm.tag.Set is scope=local, write=True (so it is in the generated include/admin-local-rwx).
- The repository owner's CLAUDE.md: 'No new suites', 'Off-limits: dom0 shell, sudo, qrexec policy edits, untagged qubes', 'Control every qube tagged win-idd-testbed. Create + tag immediately.'
- dom0/07 local.WinFullScreen returns the whole dom0 screen to the dev qube by design (its header says so), behind dom0/20's notification guard.
