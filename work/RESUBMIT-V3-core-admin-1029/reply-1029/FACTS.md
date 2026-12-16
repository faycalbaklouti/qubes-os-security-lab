# Facts for the reply on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Fable 5.1. A top-level comment on the PR, answering marmarek's issue comment 7776100555 ("I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too).") and ben-grande's 7773044561 ("The real fix belongs in libxl and the stubdomain. Interested in doing that?"). A few sentences, plain prose, no list. The reader knows libxl, the stubdomain and qubesd. Write the two PR links as the literal placeholders VMMXEN_PR_URL and STUBDOM_PR_URL (the publisher fills them in). End with no disclosure line; it is added after.

## What to say, in this order

1. The proper fix is up as two PRs: VMMXEN_PR_URL carries a libxl patch, written for upstream Xen without a Signed-off-by, that removes and adds the stubdomain's vif together with the guest's on NIC hotplug; STUBDOM_PR_URL makes the Linux stubdomain bridge the vif that arrives after boot and drop it when no emulated NIC needs it.
2. Tested on a bare-metal Qubes OS 4.3.2 host with the issue's Linux reproducer: with both changes the traffic of a running HVM on its emulated NIC follows a change of net qube and stops on netvm none; PV, PVH and PV-driver HVM qubes still switch as before. (Fill the numbers from the proof: packets per 20 s in old/new net qube.)
3. #1029 can close once the two land; ask whether they want its refusal kept meanwhile (the refusal, not the proper fix, is what #1029 carries), and say that ben's two inline requests (integration tests, moving `detach_network` to `property-set:netvm`) concern that refusal code and wait for that decision.

## Leave out

The user's DCO sentence (already said by the user on the thread), the DHCP gateway follow-up, lane and council names, model names in the body (they go in the disclosure sentence), timing promises, apologies.
