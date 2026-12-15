set -e
cd /srv/qubes-lab/runs/MV2-T/src/qubes-mirage-firewall
G="git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com"
git checkout -q -B combined-243-244 origin/main
$G merge -q --no-edit pr243 || { git checkout --ours qubes-firewall.sha256; git add qubes-firewall.sha256; $G commit -q --no-edit; }
$G merge -q --no-edit pr244 || { git checkout --ours qubes-firewall.sha256; git add qubes-firewall.sha256; $G commit -q --no-edit; }
git log --oneline -3; git diff --stat origin/main combined-243-244
git diff origin/main combined-243-244 -- rules.ml | head -5
cd /srv/qubes-lab/runs/MV2-T && (setsid ./build.sh fw-combined qubes-mirage-firewall combined-243-244 qubes-firewall > /dev/null 2>&1 < /dev/null &) ; echo build-started
