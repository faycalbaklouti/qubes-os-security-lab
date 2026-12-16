Title: block tinyproxy requests to 127.0.0.1, 10.137.255.254
Merged: True

Changes
Migrates existing qubes-whonix-specific tinyproxy filter from qubes-core-agent-linux to qubes-whonix. It seems that this belongs better here.
Note that this is not a security measure as requests to other loopback addresses are still allowed. this filter is an accommodation for whonix torification detection.
The filter file is renamed from /etc/tinyproxy/updates-blacklist to /etc/tinyproxy/updates-blocklist in order to ensure conflict-free upgrades with regards to package ownership of those files.

tinyproxy may return empty output (instead of error page) when asked for invalid address QubesOS/qubes-issues#1482
chore: remove whonix-specific updates-proxy filter from non-whonix templates QubesOS/qubes-core-agent-linux#565

Mandatory Checklist

 Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

Terms of Service, Privacy Policy, Cookie Policy, E-Sign Consent, DMCA, Imprint
Optional Checklist
The following items are optional but might be requested in certain cases.

 I have tested it locally
 I have reviewed and updated any documentation if relevant
 I am providing new code and test(s) for it

           -->
