# qubes-manager: Qube Settings keeps the PCI no-strict-reset choice per port, not per device (fixed by the #487 revision)

Tracker note, not a submission. Written by Claude Opus 5.5 on 15 Dec 2026; updated the same day after patch round 3 of the #487 revision.

On `main` 55a87fe7, the Devices tab of Qube Settings keeps the "no strict reset" choice per port. When a qube has two PCI assignments at the same port (a device replaced at the same PCI address while its old assignment stays), selecting one of them in the strict-reset dialog and pressing Apply writes the option to both. With the first commit of QubesOS/qubes-manager#487, which keeps the port id as qubesd sends it, a device added in place of another at the same port also gets the other device's choice.

How to see it: `out/PR-487/logs/exp-replace.log`, scratch tests with the repository's `test-pci-dev` fixture in its CI setup on Fedora 44, run on `main`, on the port-keyed commit a0a6da20 and on the per-device revision.

Status: fixed by the #487 revision ee251b69, which keeps the device of each assignment and compares devices, as the tab already does when it removes assignments. Nothing else to queue.
