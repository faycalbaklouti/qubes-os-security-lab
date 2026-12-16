1. Two companion PRs fix network switching for running HVMs that use only an emulated NIC. The author asks whether core-admin should refuse such switches until both fixes land, and whether to proceed with Ben's requested revisions in the meantime.

2. When someone switches the net qube of a running HVM with only an emulated NIC, traffic silently continues through the old net qube.

3. The libxl patch updates the stubdomain's vif alongside the guest's during NIC hotplug. The Linux stubdomain patch bridges a newly arrived vif and removes it when no emulated NIC needs it. This PR would temporarily reject the switch.

4. Both components need to handle the network change. The temporary refusal would give users an explicit error rather than leave them believing the switch succeeded.

5. I'd want working links to both companion PRs and confirmation that both fixes will ship together on the affected release. If they won't, I'd ask how long we expect to need the refusal and whether it covers only affected HVMs.

6. “I ran the issue's Linux reproducer on bare-metal Qubes OS 4.3.2.” I skimmed this to get to the packet counts. I read the rest.

7. Yes, to check how the packet counts were collected and how the unaffected guest types were tested. There is no “Testing and verification” section in the rendered reply.
