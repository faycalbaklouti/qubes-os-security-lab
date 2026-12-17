set -e
cd /w/obs
for repo in tpl-itl tpl-community; do
  dnf5 -q repoquery --releasever=41 --repo=$repo --qf '@@%{full_nevra}|%{vendor}\n%{obsoletes}\n' '*' > dump/$repo.obs 2>/dev/null
  dnf5 -q repoquery --releasever=41 --repo=$repo --qf '%{name}|%{epoch}|%{version}|%{release}|%{arch}\n' '*' > dump/$repo.pkgs 2>/dev/null
  echo "$repo: $(grep -c '^@@' dump/$repo.obs) packages, $(grep -v '^@@' dump/$repo.obs | grep -c . || true) obsoletes lines"
done
python3 /w/obs/match.py | head -20
