With this PR, a backup restored in paranoid mode can give disposables a VF, although paranoid mode is documented to skip PCI device assignments.

In paranoid mode the restore runs in a disposable tagged `backup-restore-mgmt`. The shipped policy lets that qube set features and properties of the qubes it restores, but it can't assign devices. `sriov-pool` is an ordinary feature, so a crafted backup can bring a disposable template with `sriov-pool` set. Every disposable started from it then gets a free matching VF from `on_domain_dispvm_created`, a device the user never assigned. On a NIC, that VF is a network interface outside sys-net and sys-firewall.

I checked the two halves separately:

| Step | Where | Result |
|---|---|---|
| Restore qube sets `sriov-pool` and `template_for_dispvms` | Qubes 4.3.2 dom0, qubes-core-dom0 4.3.53, policy as shipped | allowed; `admin.vm.device.pci.Assign` refused |
| Disposable created from that qube | qubes-core-admin unit test setup, PR head b4f3f4ce | `dom0:00_03.1 mode=required` |
| Same, without this PR | release4.3 (16d5a733) | no assignment |

One way to close it is to accept `sriov-pool` changes only from dom0, for example with an `admin-permission:admin.vm.feature.Set` handler in the extension that rejects callers other than the AdminVM. With that check, the restore qube's call fails and the disposable gets nothing. `PROHIBITED_FEATURES` doesn't fit, because it blocks dom0 as well. Test, logs and the check I used: TRACKER_PROOF_URL

Written with AI assistance (finding by Gemini 4 Neon with Claude Fable 5.2, verification by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2).
