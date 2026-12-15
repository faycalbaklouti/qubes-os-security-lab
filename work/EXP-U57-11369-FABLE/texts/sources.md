# External sources for the texts, quoted as fetched on 15 Dec 2026

## Qubes OS documentation, "Data leaks"

https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html (the same text is under /en/development/, which the user's steer links)

> the main reason is that Qubes cannot prevent an attacker who has compromised one app qube with restrictive firewall rules from leaking data via cooperative covert channels through another compromised app qube with nonrestrictive firewall rules.

> 1. **Intentional leaks.** Malicious software which actively tries to leak data out of an app qube, perhaps via cooperative covert channels established with other malicious software in another app qube ...
> 2. **Intentional sniffing.** Malicious software trying to use side channels to, e.g., actively guess some key material used in another VM by some non-malicious software there ...

> However, neither Qubes firewall nor an empty NetVM are guaranteed to protect against leaks of types 1 and 2. There are few effective, practical policy measures available to end-users today to stop the leaks of type 1. It is likely that the only way to fully protect against leaks of type 2 is to either pause or shut down all other VMs while performing sensitive operations in the target VM(s) (such as key generation).

## Wikipedia, Intel chips without SMT that have E-cores

https://en.wikipedia.org/wiki/Arrow_Lake_(microprocessor):

> Similar to what the previous generation Meteor Lake did, Arrow Lake's compute tile introduces both new Lion Cove P-cores and new Skymont E-cores.

> Simultaneous multithreading (SMT) has been removed from Arrow Lake's Lion Cove P-cores.

https://en.wikipedia.org/wiki/Lunar_Lake:

> Simultaneous multithreading (SMT) has been removed from Lunar Lake's Lion Cove P-cores.

> Lunar Lake's cluster of 4 Skymont E-cores exist on a 'Low Power Island' separate from the P-cores.

Intel's own product pages answered the fetch with a bot challenge (HTTP 403), so they aren't quoted.

## E-cores of one cluster sharing an L2 cache

No independent page could be fetched on 15 Dec: Intel's pages answered 403, Wikipedia's Gracemont and Alder Lake pages answered 429 (rate limit) after the two fetches above, and AnandTech answered with a browser check. The reply's sentence rests on the issue body ("all 4 E-cores per shared-L2 cluster") and is framed as a probable, unmeasured risk.
