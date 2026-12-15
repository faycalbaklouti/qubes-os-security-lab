# a normal features request (what qvm-features-request --commit does)
qubesdb-rm /features-request/ 2>/dev/null
qubesdb-write /features-request/supported-service.u5vtest 1
qrexec-client-vm dom0 qubes.FeaturesRequest; echo "qubes.FeaturesRequest exit $?"
