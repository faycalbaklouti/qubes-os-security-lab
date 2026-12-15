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

The same Arrow Lake page, fetched again at about 16:59Z, after the round-11 critic named the Core Ultra 7 265U:

> Arrow Lake-U uses refreshed Meteor Lake silicon fabricated on the Intel 3 node, and as such still supports HyperThreading while the rest of the Arrow Lake product line does not.

Its table lists the Core Ultra 7 265U with 2 P-cores and 4 threads. The reply therefore says "most Arrow Lake chips (all but the U series)". The page's infobox also gives "E-core L2 cache 4 MB (per cluster)" and "a cluster of four E-cores placed between two P-cores" for Arrow Lake's Skymont E-cores.

Intel's own product pages answered the fetch with a bot challenge (HTTP 403, again at 16:59Z for the 265U page), so they aren't quoted.

## E-cores of one cluster sharing an L2 cache

No independent page could be fetched on 15 Dec: Intel's pages answered 403, Wikipedia's Gracemont and Alder Lake pages answered 429 (rate limit) after the two fetches above, and AnandTech answered with a browser check. The reply's sentence about the laptop's 12th-gen E-cores rests on the issue body ("all 4 E-cores per shared-L2 cluster") and is framed as a probable, unmeasured risk. For Arrow Lake's Skymont E-cores, Wikipedia's Arrow Lake page (above) gives "E-core L2 cache 4 MB (per cluster)".
