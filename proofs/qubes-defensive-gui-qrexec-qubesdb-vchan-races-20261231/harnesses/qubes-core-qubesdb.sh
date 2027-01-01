#!/bin/bash
## Usage: qubes-core-qubesdb.sh <clone of qubes-core-qubesdb>
set -o errexit
set -o nounset
set -o pipefail

repo="$1"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

gcc -g -O1 -D_GNU_SOURCE -Wall -Wextra -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DQDB_CLIENT_SOURCE="\"${repo}/client/qdb-client.c\"" \
    -I"${repo}/include" "${here}/qubes-core-qubesdb/client_conn.c" \
    -o "${tmp}/client_conn" || { echo "cannot build client_conn.c check" >&2; exit 2; }
ASAN_OPTIONS=detect_leaks=0 "${tmp}/client_conn"
