#!/bin/bash
# Rerun kit, step 1 of 3: set up the RemoteVM test layout in dom0 of a Qubes OS 4.3 system.
#
# One system plays both sides, as in qubes-core-admin's TC_10_RemoteVM test:
# each target qube exists as an AppVM and as a RemoteVM named <qube>-remote, and
# the relay qube runs that test's test.Relay script (shipped next to this file).
#
# Creates only qubes named $P-* and the policy file /etc/qubes/policy.d/29-$P.policy,
# which names only those qubes. Remove everything with repro-cleanup.sh.
set -eu
P=${P:-rvtest}
TEMPLATE=${TEMPLATE:-$(qubes-prefs default_template)}
HERE=$(cd "$(dirname "$0")" && pwd)

for q in work relay vault drop; do
    qvm-check -q "$P-$q" 2> /dev/null || qvm-create --class AppVM --template "$TEMPLATE" --label red "$P-$q"
    qvm-prefs "$P-$q" memory 500
    qvm-prefs "$P-$q" maxmem 500
    qvm-prefs "$P-$q" vcpus 1
    qvm-prefs "$P-$q" netvm ''
done
for r in vault drop work; do
    qvm-check -q "$P-$r-remote" 2> /dev/null || qvm-create --class RemoteVM --label red \
        --property relayvm="$P-relay" --property transport_rpc=test.Relay "$P-$r-remote"
done
for q in relay work vault drop; do qvm-start --skip-if-running "$P-$q"; done

qvm-run -q -u root -p --no-gui "$P-relay" \
    'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/test.Relay && chmod 755 /usr/local/etc/qubes-rpc/test.Relay' \
    < "$HERE/test.Relay"
for q in vault drop; do
    printf '#!/bin/sh\necho "ran-in=$(hostname) source-seen=$QREXEC_REMOTE_DOMAIN"\n' | qvm-run -q -u root -p --no-gui "$P-$q" \
        'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/test.Where && chmod 755 /usr/local/etc/qubes-rpc/test.Where'
done

TMP=$(mktemp -d)
mkdir "$TMP/policy.d"
cp -a /etc/qubes/policy.d/. "$TMP/policy.d/"
cat > "$TMP/policy.d/29-$P.policy" << EOF
# RemoteVM transport-target rerun kit. Names only the $P-* qubes.
# what $P-work may do
test.Where  +direct    $P-work  $P-vault-remote  allow
test.Where  +redirect  $P-work  @anyvm           allow target=$P-drop-remote
test.Where  +default   $P-work  @default         allow target=$P-drop-remote
# what "the other system" accepts from the calling qube
test.Where  *  $P-work-remote  $P-vault  allow
test.Where  *  $P-work-remote  $P-drop   allow
EOF
qubes-policy-lint "$TMP/policy.d/29-$P.policy"
install -m 644 "$TMP/policy.d/29-$P.policy" "/etc/qubes/policy.d/29-$P.policy"
rm -rf "$TMP"
echo "setup done: prefix $P, template $TEMPLATE"
