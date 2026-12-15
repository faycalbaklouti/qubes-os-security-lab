# Context for the #272 plan round

## PR head diff (5577325, one commit on 12fc331)
```diff
diff --git a/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo b/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo
index 72bb7c476..1441f5284 100755
--- a/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo
+++ b/qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo
@@ -35,6 +35,22 @@ fi
 
 dir="$(dirname "$buildinfo")"
 
+# File names come from the build executor, only accept plain files next to
+# the buildinfo file
+sed -n '/^Checksums-Sha256:/,/^[^ ]/{ /^ /p}' < "$buildinfo" |\
+while read -r _ _ name; do
+    case "$name" in
+        ""|.*|*/*)
+            echo "ERROR: invalid file name in buildinfo: '$name'" >&2
+            exit 1
+            ;;
+    esac
+    if [ -L "$dir/$name" ] || [ ! -f "$dir/$name" ]; then
+        echo "ERROR: '$name' is not a regular file in $dir" >&2
+        exit 1
+    fi
+done || exit 1
+
 # Print everything until old Signed-Checksums-Sha256: header, skipping signature
 # header if any
 (
```

## update-rpmbuildinfo on main (12fc331), lines 36-54
```sh
dir="$(dirname "$buildinfo")"

# Print everything until old Signed-Checksums-Sha256: header, skipping signature
# header if any
(
sed -n '/^Format:/,/^Signed-Checksums-Sha256:/{/^Signed-Checksums-Sha256/d; p}' < "$buildinfo"

echo "Signed-Checksums-Sha256:"

# Then, for each file listed in Checksums-Sha256, add it to Signed-Checksums-Sha256
sed -n '/^Checksums-Sha256:/,/^[^ ]/{ /^ /p}' < "$buildinfo" |\
while read -r _ size name; do
    checksum=$(sha256sum -b "$dir/$name" | cut -c 1-64)
    size=$(stat -c '%s' "$dir/$name")
    printf ' %s %s %s\n' "$checksum" "$size" "$name"
done
) | "$gpg_client" --clearsign --local-user "$gpg_sign_key" > "$buildinfo.signed"

mv "$buildinfo.signed" "$buildinfo"
```

## Prototype of option C on scratch copies (real gpg, dash and bash), aws2, 15 Dec
```text
base: syntax+shellcheck ok
pr: syntax+shellcheck ok
new: syntax+shellcheck ok
== normal buildinfo: signed body identical to main (dash, bash)
base/dash rc=0 signed_entries=3 verify=1
pr/dash rc=0 signed_entries=3 verify=1
new/dash rc=0 signed_entries=3 verify=1
main == new (dash)
base/bash rc=0 signed_entries=3 verify=1
pr/bash rc=0 signed_entries=3 verify=1
new/bash rc=0 signed_entries=3 verify=1
main == new (bash)
== re-sign the signed file (new, dash)
re-sign rc=0 verify=1 signed_entries=3 new_hash_present=1
== traversal ../outside
base rc=0 outside_hash_in_buildinfo=1 buildinfo=replaced msg=
pr rc=1 outside_hash_in_buildinfo=0 buildinfo=untouched msg=ERROR: invalid file name in buildinfo: '../outside' 
new rc=1 outside_hash_in_buildinfo=0 buildinfo=untouched msg=ERROR: file names in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto/t-new/rpm/foo.buildinfo must not contain '/' 
== listed package not copied out (like the 25 published cases), placed first
base rc=0 listed=4 signed_entries=0
pr rc=1 listed=4 signed_entries=0
new rc=0 listed=4 signed_entries=0
== other names (new, dash): .. ./x sub/x '' .hidden
name=.. rc=0 signed_entries=4
name=./x rc=1 signed_entries=0
name=sub/x.rpm rc=1 signed_entries=0
name=.hidden.rpm rc=0 signed_entries=4
```

## Published buildinfo check: 1740 files, 25 with fewer signed than listed entries
```text
r4.3/current/host/fc41/rpm/anaconda-41.28-2.fc41.x86_64.buildinfo listed=17 signed=15 dropped=2
r4.3/current/host/fc41/rpm/anaconda-41.28-4.fc41.x86_64.buildinfo listed=17 signed=13 dropped=4
r4.3/current/host/fc41/rpm/anaconda-41.35-1.fc41.x86_64.buildinfo listed=17 signed=6 dropped=11
r4.3/current/host/fc41/rpm/anaconda-41.35-2.fc41.x86_64.buildinfo listed=17 signed=9 dropped=8
r4.3/current/host/fc41/rpm/anaconda-41.35-3.fc41.x86_64.buildinfo listed=17 signed=9 dropped=8
r4.3/current/host/fc41/rpm/dummy-psu-1.0.0-4.fc41.x86_64.buildinfo listed=6 signed=4 dropped=2
r4.3/current/host/fc41/rpm/dummy-psu-1.0.1-4.fc41.x86_64.buildinfo listed=6 signed=1 dropped=5
r4.3/current/host/fc41/rpm/libvirt-python-10.5.0-3.fc41.x86_64.buildinfo listed=4 signed=2 dropped=2
r4.3/current/host/fc41/rpm/xorg-x11-server-21.1.21-3.fc41.x86_64.buildinfo listed=14 signed=5 dropped=9
r4.3/current/vm/fc42/rpm/dummy-psu-1.0.0-4.fc42.x86_64.buildinfo listed=6 signed=2 dropped=4
r4.3/current/vm/fc43/rpm/dummy-psu-1.0.0-3.fc43.x86_64.buildinfo listed=6 signed=5 dropped=1
r4.3/current/vm/fc43/rpm/dummy-psu-1.0.0-4.fc43.x86_64.buildinfo listed=6 signed=1 dropped=5
r4.3/current/vm/fc43/rpm/dummy-psu-1.0.1-4.fc43.x86_64.buildinfo listed=6 signed=4 dropped=2
r4.3/current-testing/host/fc41/rpm/anaconda-41.28-1.fc41.x86_64.buildinfo listed=17 signed=7 dropped=10
r4.3/current-testing/host/fc41/rpm/anaconda-41.28-2.fc41.x86_64.buildinfo listed=17 signed=15 dropped=2
r4.3/current-testing/host/fc41/rpm/anaconda-41.28-3.fc41.x86_64.buildinfo listed=17 signed=8 dropped=9
r4.3/current-testing/host/fc41/rpm/anaconda-41.28-4.fc41.x86_64.buildinfo listed=17 signed=13 dropped=4
r4.3/current-testing/host/fc41/rpm/anaconda-41.35-1.fc41.x86_64.buildinfo listed=17 signed=6 dropped=11
r4.3/current-testing/host/fc41/rpm/anaconda-41.35-2.fc41.x86_64.buildinfo listed=17 signed=9 dropped=8
r4.3/current-testing/host/fc41/rpm/anaconda-41.35-3.fc41.x86_64.buildinfo listed=17 signed=9 dropped=8
r4.3/current-testing/host/fc41/rpm/dummy-psu-1.0.0-4.fc41.x86_64.buildinfo listed=6 signed=4 dropped=2
r4.3/current-testing/host/fc41/rpm/dummy-psu-1.0.1-4.fc41.x86_64.buildinfo listed=6 signed=1 dropped=5
r4.3/current-testing/host/fc41/rpm/libvirt-python-10.5.0-3.fc41.x86_64.buildinfo listed=4 signed=2 dropped=2
r4.3/current-testing/host/fc41/rpm/libwnck3-43.0-10.fc41.x86_64.buildinfo listed=6 signed=1 dropped=5
r4.3/current-testing/host/fc41/rpm/xorg-x11-server-21.1.21-3.fc41.x86_64.buildinfo listed=14 signed=5 dropped=9
```