#!/bin/bash
# Sets up the Qubes security review harness on the lab host. Safe to run again, and needed
# again after a reboot (the network namespace does not survive one). Keys are not handled
# here: see README.md, "Credentials".
set -uo pipefail
H=/srv/qubes-lab/harness
mkdir -p "$H/logs" "$H/runs"
LOG=$H/logs/setup.log
: > "$LOG"
ok() { echo "OK $*" | tee -a "$LOG"; }
fail() { echo "FAIL $*" | tee -a "$LOG"; }
cd "$H"

NV=$(curl -fsSL https://nodejs.org/dist/index.json | python3 -c 'import json,sys; print(next(x["version"] for x in json.load(sys.stdin) if x["lts"]))')
if [ "$("$H/node/bin/node" --version 2>/dev/null)" != "$NV" ]; then
  T=node-$NV-linux-x64.tar.xz
  if curl -fsSLO "https://nodejs.org/dist/$NV/$T" && curl -fsSL "https://nodejs.org/dist/$NV/SHASUMS256.txt" | grep " $T\$" | sha256sum -c - >> "$LOG" 2>&1; then
    tar -xJf "$T" -C "$H" && ln -sfn "$H/node-$NV-linux-x64" "$H/node" && rm -f "$T"
  else
    fail "node $NV download or checksum"
  fi
fi
export PATH=$H/npm/bin:$H/node/bin:$HOME/.local/bin:$PATH
ok "node $(node --version)"
if npm install -g --prefix "$H/npm" @anthropic-ai/claude-code @google/gemini-cli >> "$LOG" 2>&1; then
  ok "claude $(claude --version | head -1), gemini $(gemini --version | head -1)"
else
  fail "reviewer CLIs"
fi

command -v uv > /dev/null || curl -LsSf https://astral.sh/uv/install.sh | sh >> "$LOG" 2>&1
rm -rf "$H/venv"
if uv venv -q "$H/venv" && uv pip install -q --python "$H/venv/bin/python" semgrep bandit flawfinder >> "$LOG" 2>&1; then
  ok "uv $(uv --version | awk '{print $2}'), semgrep $("$H/venv/bin/semgrep" --version), bandit, flawfinder"
else
  fail "analyzer venv"
fi
if sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q cppcheck clang-tidy clang-tools shellcheck socat >> "$LOG" 2>&1; then
  ok "cppcheck, clang-tidy, scan-build, shellcheck, socat"
else
  fail "apt packages"
fi
if [ ! -x "$H/codeql/codeql" ]; then
  curl -fsSL -o codeql.tgz https://github.com/github/codeql-action/releases/latest/download/codeql-bundle-linux64.tar.gz &&
    tar -xzf codeql.tgz -C "$H" && rm -f codeql.tgz
fi
[ -x "$H/codeql/codeql" ] && ok "codeql $("$H/codeql/codeql" version --format=terse)" || fail "codeql"

for U in qsr-claude qsr-gemini; do
  id "$U" > /dev/null 2>&1 || sudo useradd --create-home --shell /bin/bash --comment "security review lane" "$U"
  sudo install -d -m 700 -o "$U" -g "$U" "/home/$U/.config" "/home/$U/.config/qsr"
done
sudo install -d -m 700 -o qsr-claude -g qsr-claude /home/qsr-claude/.claude
sudo install -m 600 -o qsr-claude -g qsr-claude "$H/etc/claude-settings.json" /home/qsr-claude/.claude/settings.json
sudo install -d -m 700 -o qsr-gemini -g qsr-gemini /home/qsr-gemini/.gemini
sudo install -m 600 -o qsr-gemini -g qsr-gemini "$H/etc/gemini-settings.json" /home/qsr-gemini/.gemini/settings.json
ok "lane users: $(id -un qsr-claude) $(id -un qsr-gemini)"

sudo ip netns list | grep -qw qsr || sudo ip netns add qsr
sudo ip netns exec qsr ip link set lo up
sudo install -d -m 755 /etc/netns/qsr
printf '127.0.0.1 localhost\n127.0.1.1 %s\n' "$(hostname)" | sudo tee /etc/netns/qsr/hosts > /dev/null
: | sudo tee /etc/netns/qsr/resolv.conf > /dev/null
ok "netns qsr: $(sudo ip netns exec qsr ip -o link | awk -F': ' '{print $2}' | tr '\n' ' ')"

if (cd "$H/pkg" && uv sync -q >> "$LOG" 2>&1); then
  ln -sfn "$H/pkg/.venv/bin/qsr-review" "$H/bin/qsr-review" && ok "qsr-review driver"
else
  fail "driver package"
fi
grep -E '^(OK|FAIL)' "$LOG"
