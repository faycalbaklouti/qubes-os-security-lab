#!/bin/bash
# Compiles the AppArmor files of bootclockrandomization and
# apparmor-profile-dist with apparmor_parser -Q (nothing is loaded into the
# kernel) and reads the compiled rules.
#
#   check.sh BOOTCLOCKRANDOMIZATION-TREE APPARMOR-PROFILE-DIST-TREE
#
# The profile of bootclockrandomization includes <abstractions/base>. A small
# stand-in for it includes the base.d folder, so the file of
# apparmor-profile-dist is part of the compiled profile, as on a Kicksecure
# system. Prints "PASS:" and "FAIL:" lines. Needs apparmor_parser.

BOOT=$(cd "$1" && pwd)
DIST=$(cd "$2" && pwd)
RUN=$(mktemp -d /tmp/apparmor-check.XXXXXX)
trap 'rm -rf "$RUN"' EXIT
INC="$RUN/inc"
mkdir -p "$INC/tunables" "$INC/abstractions/base.d" "$INC/local"

result() {
    if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; fi
}

cat > "$INC/tunables/global" <<'EOF'
@{PROC}=/proc/
@{run}=/run/ /var/run/
EOF
echo '#include if exists <abstractions/base.d>' > "$INC/abstractions/base"
: > "$INC/abstractions/bash"
: > "$INC/local/bootclockrandomization"
cp "$DIST/etc/apparmor.d/abstractions/base.d/kicksecure" "$INC/abstractions/base.d/kicksecure"

# bootclockrandomization, compiled with the base abstraction of Kicksecure.
apparmor_parser -Q -b "$INC" -I "$INC" --dump=rule-exprs \
    "$BOOT/etc/apparmor.d/bootclockrandomization" > "$RUN/boot.rules" 2>&1
result "$?" "apparmor_parser -Q accepts the profile of bootclockrandomization with the base abstraction"

# A reference profile with known permissions.
cat > "$RUN/ref" <<'EOF'
#include <tunables/global>
profile ref /usr/bin/ref {
  #include <abstractions/base>
  /ref/r r,
  /ref/rwk rwk,
}
EOF
apparmor_parser -Q -b "$INC" -I "$INC" --dump=rule-exprs "$RUN/ref" > "$RUN/ref.rules" 2>&1
result "$?" "apparmor_parser -Q accepts the abstraction of apparmor-profile-dist"

# The compiled rules come as "aare: SOURCE -> REGEX" followed by
# "rule: ... (ALLOW-MASK/..."; SOURCE is the expression of the profile.
mask() {   # FILE SOURCE: the allow mask of the rule written as SOURCE
    E="$2" awk '$1 == "aare:" && $2 == ENVIRON["E"] { found = 1; next }
        found && $1 == "rule:" { m = $(NF - 1); sub(/^\(/, "", m); sub(/\/.*/, "", m); print m; exit }' "$1"
}
has_rule() {   # FILE SOURCE
    E="$2" awk '$1 == "aare:" && $2 == ENVIRON["E"] { found = 1 } END { exit !found }' "$1"
}

R=$(mask "$RUN/ref.rules" /ref/r)
RWK=$(mask "$RUN/ref.rules" /ref/rwk)

# bootclockrandomization: the template marker
M=$(mask "$RUN/boot.rules" '{/run,/var/run}/qubes/this-is-templatevm')
[ -n "$M" ] && [ "$M" = "$R" ]
result "$?" "bootclockrandomization may read /run/qubes/this-is-templatevm (mask '${M:-none}')"

# apparmor-profile-dist: machine-id and faillock
M=$(mask "$RUN/ref.rules" /var/lib/dbus/machine-id)
[ -n "$M" ] && [ "$M" = "$R" ]
result "$?" "every profile may only read /var/lib/dbus/machine-id (mask '${M:-none}')"
has_rule "$RUN/ref.rules" '/var/lib/dbus/machine-id.*'
result "$((! $?))" "no profile may write files like /var/lib/dbus/machine-id.XXXX"
M=$(mask "$RUN/ref.rules" '/run/faillock/*')
[ -n "$M" ] && [ "$M" = "$RWK" ]
result "$?" "every profile may read, write and lock a file directly in /run/faillock (mask '${M:-none}')"
has_rule "$RUN/ref.rules" '/run/faillock/**'
result "$((! $?))" "no profile may use a file in a folder below /run/faillock"
