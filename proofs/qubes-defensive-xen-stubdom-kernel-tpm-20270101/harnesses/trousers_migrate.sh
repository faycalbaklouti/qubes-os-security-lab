#!/bin/bash
# Runs sbin/trousers_changer_migrate in a scratch directory. The script's
# /var/lib/tpm is replaced by a path below the scratch directory and
# trousers_changer_identify by a stand-in that only creates the symlink to a
# per-TPM directory, so no TPM and no real /var/lib is touched.
#
# usage: trousers_migrate.sh MIGRATE_SCRIPT {fresh|interrupted|migrated}
#
# fresh: /var/lib/tpm is a directory with state. interrupted: the run
# stopped after the identify step, so /var/lib/tpm is a symlink and
# /var/lib/tpm.migrating still holds the state. migrated: nothing left to do.
# Exit status: 0 the state is in the linked directory, the migrating
# directory is gone and the script succeeded, 1 it is not, 2 setup error.
set -u
script="$1"
scenario="$2"

run_dir="$(mktemp -d /tmp/trousers-migrate.XXXXXX)"
trap 'rm -rf "$run_dir"' EXIT

tpm_dir="$run_dir/var/lib/tpm"
mkdir -p "$run_dir/var/lib" "$run_dir/bin"

if ! grep -q '^TPM_DIR=/var/lib/tpm$' "$script"; then
    echo "TPM_DIR not found in $script" >&2
    exit 2
fi
sed "s#^TPM_DIR=/var/lib/tpm\$#TPM_DIR=$tpm_dir#" "$script" >"$run_dir/migrate"

cat >"$run_dir/bin/trousers_changer_identify" <<EOF
#!/bin/sh -e
mkdir -p "$run_dir/var/lib/tpms/ID"
ln -s tpms/ID "$tpm_dir"
EOF
chmod +x "$run_dir/bin/trousers_changer_identify"

case "$scenario" in
    fresh)
        mkdir "$tpm_dir"
        echo owner >"$tpm_dir/system.data"
        ;;
    interrupted)
        mkdir -p "$run_dir/var/lib/tpms/ID" "$tpm_dir.migrating"
        ln -s tpms/ID "$tpm_dir"
        echo owner >"$tpm_dir.migrating/system.data"
        ;;
    migrated)
        mkdir -p "$run_dir/var/lib/tpms/ID"
        ln -s tpms/ID "$tpm_dir"
        echo owner >"$tpm_dir/system.data"
        ;;
    *) echo "unknown scenario '$scenario'" >&2; exit 2 ;;
esac

PATH="$run_dir/bin:$PATH" dash "$run_dir/migrate" 2>"$run_dir/stderr"
rc=$?

if [ "$rc" -eq 0 ] && [ -h "$tpm_dir" ] && [ "$(cat "$tpm_dir/system.data" 2>/dev/null)" = owner ] \
        && [ ! -e "$tpm_dir.migrating" ]; then
    echo "PASS $scenario"
    exit 0
fi
echo "FAIL $scenario (status $rc): $(tr '\n' ' ' <"$run_dir/stderr")"
exit 1
