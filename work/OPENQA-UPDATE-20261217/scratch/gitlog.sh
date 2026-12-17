
set -u
cd /srv/qubes-lab/repos
echo "=== core-admin v4.3.53..v4.3.55"
git -C qubes-core-admin log --no-merges --format='%h %ad %an <%ae> | %s' --date=short v4.3.53..v4.3.55
echo "=== core-admin merges"
git -C qubes-core-admin log --merges --format='%h %ad %an | %s' --date=short v4.3.53..v4.3.55
echo "=== core-admin files"
git -C qubes-core-admin diff --stat v4.3.53 v4.3.55 | tail -40
echo "=== vmm-xen v4.19.6-7..v4.19.6-9"
git -C qubes-vmm-xen log --format='%h %ad %an | %s' --date=short v4.19.6-7..v4.19.6-9
git -C qubes-vmm-xen diff --stat v4.19.6-7 v4.19.6-9 | tail -20
echo "=== pdf-converter tags"
git -C qubes-app-linux-pdf-converter tag -l 'v2.2*'
git -C qubes-app-linux-pdf-converter log --format='%h %ad %an | %s' --date=short v2.2.1..v2.2.2 2>&1 | head -30
echo "=== kernel repo"
ls -d qubes-linux-kernel* 2>&1
git -C qubes-linux-kernel tag -l 'v6.18.6*' 2>&1 | tail -5
git -C qubes-linux-kernel log --format='%h %ad %an | %s' --date=short v6.18.66-1..v6.18.68-1 2>&1 | head -30
