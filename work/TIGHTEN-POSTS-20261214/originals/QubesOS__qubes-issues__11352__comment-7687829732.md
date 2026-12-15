You're right that the issue is the mismatch between the docs and what the service does, and sorry for the confusion. Our original write-up, which is what was pasted here, framed it as a leak, and that was wrong.

On your question about the threat model: no attacker is involved. Stopping or restarting the service takes root in the firewall qube, so nothing in a qube behind it can cause this. The only effect is on qubes behind it whose rules block something. While the service is stopped or restarting, those rules don't apply, but the docs say traffic is blocked.

So the patch only makes sense if the maintainers want the documented behaviour. If a stopped service is meant to leave traffic unfiltered, as you expect, the docs should say so and the patch can be dropped.

Written with AI assistance.