# QubesOS/qubes-issues#11398

split-gpg: a client can make the backend trust any key in its keyring, for all clients [sec:low]

Decision: left as is.

Lead says a compromised client can make the backend vouch for a key towards other clients, with both preconditions (key already in the backend keyring, a qubes.Gpg policy added; qubes.Gpg2 not affected). Real-hardware run shown in Actual behavior.
