#!/bin/bash
## Run the whonix-firewall dry-run test suite of a checkout inside a private
## mount namespace, so that the system paths the suite writes to stay intact.
## Usage: whonix-dry-run.sh CHECKOUT OUTPUT_DIR
set -o errexit
set -o nounset
set -o pipefail

checkout="$(cd "${1}" && pwd)"
output_dir="${2}"
mkdir --parents -- "${output_dir}"
output_dir="$(cd "${output_dir}" && pwd)"
scratch="$(mktemp --directory /tmp/whonix-dry-run.XXXXXX)"
trap 'rm --recursive --force -- "${scratch}"' EXIT

export checkout output_dir scratch
unshare --mount --propagation private bash -c '
set -o errexit
set -o nounset
set -o pipefail
for dir in /usr/bin /usr/libexec /usr/share /etc /var/lib /run; do
  name="$(printf "%s" "${dir}" | tr / _)"
  mkdir --parents -- "${scratch}/up${name}" "${scratch}/work${name}"
  mount -t overlay overlay \
    -o "lowerdir=${dir},upperdir=${scratch}/up${name},workdir=${scratch}/work${name}" \
    "${dir}"
done
printf "#!/bin/sh\nexec rm \"\$@\"\n" > /usr/bin/safe-rm
chmod +x /usr/bin/safe-rm
mkdir --parents -- /usr/libexec/helper-scripts
printf "check_variable_name() { [[ \"\${1}\" =~ ^[a-zA-Z_][a-zA-Z0-9_]*\$ ]]; }\n" \
  > /usr/libexec/helper-scripts/strings.bsh
cd "${checkout}"
CI=true ./tests/test_firewall_dry_run.sh "${output_dir}"
'
