#!/bin/bash
## Compile Client_eth from a qubes-mirage-firewall checkout against minimal
## stand-ins for the Mirage-only modules (no Mirage toolchain is needed) and
## replay a client restart that reuses an IP address.
## Usage: client-eth-check.sh MIRAGE_FIREWALL_SRC
set -o errexit -o nounset -o pipefail
src="$(cd "$1" && pwd)"
here="$(cd "$(dirname "$0")" && pwd)/client_eth_stubs"
export TMPDIR=/tmp
run="$(mktemp -d /tmp/client-eth-check.XXXXXX)"
trap 'rm -rf -- "${run}"' EXIT
cp -- "${here}"/*.ml "${here}"/*.mli "${run}/"
cp -- "${src}/client_eth.ml" "${src}/client_eth.mli" "${run}/"
cd "${run}"
ocamlfind ocamlopt -package lwt,ipaddr,macaddr,logs -linkpkg \
  fw_utils.ml dao.ml arp_packet.mli arp_packet.ml client_eth.mli client_eth.ml \
  test_client_eth.ml -o test_client_eth
for mode in noguard guard; do
  printf '%s\n' "--- dispatcher: ${mode}"
  ./test_client_eth "${mode}"
done
