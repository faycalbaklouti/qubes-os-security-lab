#!/bin/bash
## Run enable-firewall of a checkout in a Qubes TemplateVM without any Whonix
## or host marker, with whonix_firewall replaced by a stub. Runs in private
## mount and network namespaces, so the system stays intact.
## Usage: enable-firewall-templatevm.sh CHECKOUT
set -o errexit
set -o nounset
set -o pipefail

checkout="$(cd "${1}" && pwd)"
scratch="$(mktemp --directory /tmp/enable-firewall.XXXXXX)"
trap 'rm --recursive --force -- "${scratch}"' EXIT

export checkout scratch
unshare --mount --net --propagation private bash -c '
set -o nounset
set -o pipefail
for dir in /usr/bin /usr/libexec /run; do
  name="$(printf "%s" "${dir}" | tr / _)"
  mkdir --parents -- "${scratch}/up${name}" "${scratch}/work${name}"
  mount -t overlay overlay \
    -o "lowerdir=${dir},upperdir=${scratch}/up${name},workdir=${scratch}/work${name}" \
    "${dir}"
done
mkdir --parents -- /usr/libexec/whonix-firewall /run/qubes
cp -- "${checkout}/usr/libexec/whonix-firewall/enable-firewall" \
  /usr/libexec/whonix-firewall/enable-firewall
printf "#!/bin/sh\ntouch /run/whonix-firewall-called\n" > /usr/bin/whonix_firewall
chmod +x /usr/bin/whonix_firewall /usr/libexec/whonix-firewall/enable-firewall
touch /run/qubes/this-is-templatevm
exit_code=0
nftables_cmd=true /usr/libexec/whonix-firewall/enable-firewall || exit_code=$?
called=no
failed=no
[ -e /run/whonix-firewall-called ] && called=yes
[ -e /run/qubes-service/whonix-firewall-failed ] && failed=yes
printf "enable-firewall exit=%s whonix_firewall_started=%s failed_status=%s\n" \
  "${exit_code}" "${called}" "${failed}"
'
