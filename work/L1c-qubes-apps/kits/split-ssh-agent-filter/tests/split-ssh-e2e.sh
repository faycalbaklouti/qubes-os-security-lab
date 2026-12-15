#!/bin/bash
# Runs in a Fedora 44 container with openssh-clients + socat.
# /src = qubes-app-linux-split-ssh checkout. Two "client qubes" reach the
# vault's agent "work" through the real qubes.SshAgent service script, the
# way qrexec runs it (stdin/stdout = the client's connection).
set -u
install -m 0755 /src/qubes-rpc/qubes.SshAgent /usr/local/bin/qubes.SshAgent
if [ -e /src/src/ssh-agent-filter ]; then
    install -D -m 0755 /src/src/ssh-agent-filter /usr/lib/split-ssh/ssh-agent-filter
fi
mkdir -p /run/split-ssh
ssh-agent -a /run/split-ssh/work.sock >/dev/null
ssh-keygen -q -t ed25519 -N '' -C vault-key -f /root/vault-key
SSH_AUTH_SOCK=/run/split-ssh/work.sock ssh-add -q /root/vault-key

# client socket: every connection runs qubes.SshAgent+work, like qrexec does
client() {
    socat UNIX-LISTEN:/tmp/$1.sock,fork \
        EXEC:/usr/local/bin/qubes.SshAgent,setsid 2>/dev/null &
    sleep 0.3
}
export QREXEC_SERVICE_ARGUMENT=work
client clientA
client clientB

echo "## $(rpm -q openssh-clients socat)"
echo "## client B lists keys before:"
SSH_AUTH_SOCK=/tmp/clientB.sock ssh-add -l
echo "## client A (compromised) runs: ssh-add -D; ssh-add -x (lock)"
SSH_AUTH_SOCK=/tmp/clientA.sock ssh-add -D 2>&1
printf 'pw\npw\n' | SSH_AUTH_SOCK=/tmp/clientA.sock ssh-add -x 2>&1 || true
echo "## client B lists keys after:"
SSH_AUTH_SOCK=/tmp/clientB.sock ssh-add -l 2>&1
echo "## vault itself:"
SSH_AUTH_SOCK=/run/split-ssh/work.sock ssh-add -l 2>&1
echo "## client B signs with the vault key (ssh-keygen -Y sign via the agent):"
echo data > /tmp/msg; cp /root/vault-key.pub /tmp/only.pub  # no private key next to it
SSH_AUTH_SOCK=/tmp/clientB.sock ssh-keygen -q -Y sign -f /tmp/only.pub -n file /tmp/msg >/dev/null 2>&1 \
    && echo "signature OK" || echo "signing failed"
