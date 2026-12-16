Fix reporting exceptions

When running state hits exception, there is no qube name prefix in the
output, just the exception message (like "missing
qubes-mgmt-salt-vm-connector"). Make error handling prepared for such
case too.
