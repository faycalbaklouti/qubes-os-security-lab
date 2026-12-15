
set -u
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/live/rpms
rm -rf x55 && mkdir x55 && cd x55 && rpm2cpio ../qubes-core-dom0-4.3.55-1.fc41.noarch.rpm | cpio -idm --quiet 2>/dev/null
P=$(ls -d usr/lib/python3*/site-packages/qubes)
echo "package python dir: $P"
cd /srv/lanes/RESUBMIT-CODE-core-admin/work/qubes-core-admin
n=0; bad=0
for f in $(git ls-tree -r --name-only origin/release4.3 -- qubes | grep '\.py$'); do
  n=$((n+1))
  a=$(git show origin/release4.3:$f | sha256sum | cut -d' ' -f1)
  b=$(sha256sum /srv/lanes/RESUBMIT-CODE-core-admin/work/live/rpms/x55/$P/${f#qubes/} 2>/dev/null | cut -d' ' -f1)
  [ "$a" = "$b" ] || { bad=$((bad+1)); echo "DIFF $f"; }
done
echo "compared $n .py files of release4.3 d092db8b with the signed 4.3.55-1 package: $bad differ"
for f in qubes/vm/dispvm.py qubes/ext/admin.py qubes/vm/mix/net.py qubes/app.py; do echo "$(git show origin/release4.3:$f | sha256sum | cut -c1-16)  $(sha256sum /srv/lanes/RESUBMIT-CODE-core-admin/work/live/rpms/x55/$P/${f#qubes/} | cut -c1-16)  $f"; done
cat version; git show origin/release4.3:version
rm -rf /srv/lanes/RESUBMIT-CODE-core-admin/work/live/rpms/x55
