qvm-run -p --no-gui e2e-l1w-gui 'qrexec-client-vm e2e-l1w-work admin.vm.device.pci.Assign+dom0+00_14.2 < /tmp/assign-work' | od -c | head -3
grep -n -C 1 '00_14.2' /var/lib/qubes/qubes.xml
