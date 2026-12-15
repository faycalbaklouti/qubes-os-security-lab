# runs in the client as user: the client-side checks of tests/splitssh/tests.py (test_020, 030, 040), by hand
S=$HOME/.split-ssh/work.sock
t() { name=$1; shift; if "$@"; then echo "PASS $name"; else echo "FAIL $name"; fi; }
echo "\$ ssh-add -l (client)"; SSH_AUTH_SOCK=$S ssh-add -l
t "test_030_forwarded_sign (ssh-add -L > /tmp/agent.pub && ssh-add -T /tmp/agent.pub)" sh -c "SSH_AUTH_SOCK=$S ssh-add -L > /tmp/agent.pub && SSH_AUTH_SOCK=$S ssh-add -T /tmp/agent.pub"
t "test_040_private_key_stays_in_vault (no key file on the client, -L gives only public keys)" sh -c "! test -e \$HOME/.ssh/identities.d/work/id_plain && SSH_AUTH_SOCK=$S ssh-add -L | grep -vq 'PRIVATE KEY' && SSH_AUTH_SOCK=$S ssh-add -L | grep -q '^ssh-'"
