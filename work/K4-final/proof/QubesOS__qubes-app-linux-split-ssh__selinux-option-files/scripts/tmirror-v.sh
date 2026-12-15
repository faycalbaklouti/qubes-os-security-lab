# runs in the vault as user: the vault-side checks of the repo's tests/splitssh/tests.py (test_000, 010, 050, 060, 070), by hand
export SSH_AUTH_SOCK=/run/split-ssh/work.sock
t() { name=$1; shift; if "$@"; then echo "PASS $name"; else echo "FAIL $name"; fi; }
echo "\$ ssh-add -l"; ssh-add -l
t "test_000_agent_holds_key (ssh-add -l lists no-options ED25519)" sh -c 'ssh-add -l | grep -q "no-options (ED25519)"'
t "test_010_cli_list (split-ssh list work exits 0)" sh -c 'split-ssh list work >/dev/null'
t "test_050_cli_reload (split-ssh reload work exits 0, key still listed)" sh -c 'split-ssh reload work >/dev/null 2>&1 && ssh-add -l | grep -q no-options'
rm -f /tmp/dummy-key /tmp/dummy-key.pub; ssh-keygen -q -t ed25519 -N '' -C dummy-test -f /tmp/dummy-key
t "test_060_cli_add_passthrough (split-ssh add work /tmp/dummy-key)" sh -c 'split-ssh add work /tmp/dummy-key >/dev/null 2>&1 && ssh-add -l | grep -q dummy-test && ssh-add -l | grep -q no-options'
t "test_070_cli_rejects_bad_agent (split-ssh list ../etc fails)" sh -c '! split-ssh list ../etc 2>/dev/null'
