
cd /srv/qubes-lab/repos/qubes-linux-kernel
for br in main stable-6.18 stable-6.12 stable-6.6 stable-6.1; do
  echo "##### $br $(git rev-parse --short origin/$br) version=$(git show origin/$br:version) rel=$(git show origin/$br:rel 2>/dev/null)"
  git show origin/$br:kernel.spec.in | grep -E "^Patch[0-9]*:" | sed -E 's/^Patch[0-9]*:[[:space:]]*//' | sort > /tmp/eu-patches-$br.txt
  wc -l < /tmp/eu-patches-$br.txt
done
echo "##### in stable-6.18 but not stable-6.12"; comm -23 /tmp/eu-patches-stable-6.18.txt /tmp/eu-patches-stable-6.12.txt
echo "##### in main but not stable-6.12"; comm -23 /tmp/eu-patches-main.txt /tmp/eu-patches-stable-6.12.txt
echo "##### in stable-6.12 but not stable-6.18"; comm -13 /tmp/eu-patches-stable-6.18.txt /tmp/eu-patches-stable-6.12.txt
echo "##### in stable-6.18 but not stable-6.6"; comm -23 /tmp/eu-patches-stable-6.18.txt /tmp/eu-patches-stable-6.6.txt
echo "##### in stable-6.18 but not stable-6.1"; comm -23 /tmp/eu-patches-stable-6.18.txt /tmp/eu-patches-stable-6.1.txt
echo "##### stable-6.12 full list"; cat /tmp/eu-patches-stable-6.12.txt
rm -f /tmp/eu-patches-*.txt

