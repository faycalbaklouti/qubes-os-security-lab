#!/bin/bash
# Template-level arm for one tree of qubes-ansible-collections.
# Runs, unchanged, the playbook's "Install split-GPG RPC policy" play and the
# test's "Verify split-GPG dom0 policy" play, both taken from the tree under
# test, with the variables tests/test.yml passes (vault ci-vault-gpg, client
# ci-work). /etc is an overlay in a private mount namespace, so the host's
# /etc is not changed.
# usage: policy-arm.sh <git dir> <rev> <label>
set -u
repo=$1 rev=$2 label=$3
here=$(cd "$(dirname "$0")" && pwd)
venv=/srv/lanes/RESUBMIT-V3-ansible-collections/scratch/lintenv
work=$(mktemp -d /srv/lanes/RESUBMIT-V3-ansible-collections/scratch/arm-"$label".XXXX)
mkdir -p "$work/tree" "$work/upper" "$work/owork"
git -C "$repo" archive "$rev" | tar -x -C "$work/tree"
echo "== $label: rev $(git -C "$repo" rev-parse "$rev") tree $(git -C "$repo" rev-parse "$rev^{tree}")"
"$venv/bin/python3" "$here/extract-plays.py" "$work/tree" > "$work/tree/playbooks/arm-driver.yml" || exit 1
unshare -m --propagation private bash -c '
  set -u
  mount -t overlay overlay -o lowerdir=/etc,upperdir="$1/upper",workdir="$1/owork" /etc || exit 1
  getent group qubes >/dev/null || groupadd qubes
  mkdir -p /etc/qubes/policy.d
  cd "$1/tree"
  ANSIBLE_NOCOLOR=1 ANSIBLE_STDOUT_CALLBACK=default "$2/bin/ansible-playbook" -i localhost, \
    -e "{\"gpg_vaults_map\": {\"ci-vault-gpg\": [\"ci-work\"]}, \"test_prefix\": \"ci\", \"ansible_become\": false}" \
    playbooks/arm-driver.yml
  rc=$?
  echo "-- /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy as written:"
  cat /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy
  echo "ARM $3 rc=$rc"
  exit $rc
' arm "$work" "$venv" "$label"
rc=$?
rm -rf "$work"
exit $rc
