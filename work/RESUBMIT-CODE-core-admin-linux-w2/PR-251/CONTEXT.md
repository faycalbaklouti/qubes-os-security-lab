# Context: QubesOS/qubes-core-admin-linux#251 as it is today (head f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f, base a2ff2c3b28, main now 2532b67)

## Commit messages
--- f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f
dracut: honour repeated rd.qubes.hide_pci options

dracut's getarg returns only the last occurrence of an option. With
"rd.qubes.hide_pci=03:00.0 rd.qubes.hide_pci=04:00.0" on the kernel
command line, 03:00.0 stayed bound to its dom0 driver, without any
warning.

Collect the values of all occurrences with getargs.

Fixes QubesOS/qubes-issues#11359
Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>

## Diff against the base
~~~diff
diff --git a/dracut/modules.d/90qubes-pciback/qubes-pciback.sh b/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
index 713908c..d8deb52 100755
--- a/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
+++ b/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
@@ -52,7 +52,10 @@ fi
 HIDE_PCI=$(set -o pipefail; { lspci -mm -n | awk "/^[^ ]* \"$re/ {print \$1}";}) ||
     die 'Cannot obtain list of PCI devices to unbind.'
 
-manual_pcidevs=$(getarg rd.qubes.hide_pci)
+# getargs prints one line per occurrence, and the option name for one
+# without a value
+manual_pcidevs=$(getargs rd.qubes.hide_pci | grep -vxF rd.qubes.hide_pci)
+manual_pcidevs=${manual_pcidevs//$'\n'/,}
 case $manual_pcidevs in
 (*[!0-9a-f_.:,-]*) warn 'Bogus rd.qubes.hide_pci option - fix your kernel command line!';;
 esac
~~~