#!/bin/sh
id=$(xl domid e2e-rcaw-win-dm)
echo "stubdom id=$id target=$(xenstore-read /local/domain/$id/target)"
xl debug-keys q
xl dmesg | awk -v d="domain $id:" 'index($0, "General information for " d) {p=1} p && /General information for domain/ && !index($0, d) {p=0} p' | grep -i -E "General information|paging assistance|vm_assist|handle|HVM|PV" | head -8
