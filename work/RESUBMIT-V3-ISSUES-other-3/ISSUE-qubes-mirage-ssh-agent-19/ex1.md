<!-- source: https://github.com/reynir/qubes-mirage-ssh-agent/issues/16 -->
# Does not work with ed25519 keys

Attempts to execute ssh-add with an ed25519 key yield the following output:

Could not add identity "/home/user/.ssh/id\_ed25519": communication with agent failed
