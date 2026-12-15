# runs as the normal user inside the throwaway qube: 24 values of 3000 bytes, then one qubes.FeaturesRequest call
qubesdb-rm /features-request/ 2>/dev/null
v=$(head -c 3000 /dev/zero | tr '\0' A)
for i in $(seq -w 1 24); do qubesdb-write /features-request/x-u5v-$i "$v"; done
echo "keys: $(qubesdb-list /features-request/ | wc -l), bytes: $(qubesdb-multiread /features-request/ | wc -c)"
qrexec-client-vm dom0 qubes.FeaturesRequest; echo "qubes.FeaturesRequest exit $?"
