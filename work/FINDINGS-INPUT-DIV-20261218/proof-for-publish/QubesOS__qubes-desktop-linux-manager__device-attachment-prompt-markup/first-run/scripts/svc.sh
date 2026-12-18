for s in e2e.InpDiv e2e.InpDivDef e2e.InpDivB; do
  printf '#!/bin/sh\necho ALLOWED-$(qubesdb-read /name)\n' > /etc/qubes-rpc/$s
  chmod +x /etc/qubes-rpc/$s
done
ls -la /etc/qubes-rpc/e2e.* | sed "s/^/   $(qubesdb-read /name): /"
