
import pathlib, sys
root = pathlib.Path('/srv/qubes-lab/runs/completion-20261212/R1/src/qubes-core-admin-linux/dom0-updates')
def sub(text, old, new):
    assert text.count(old) == 1, (text.count(old), old[:80])
    return text.replace(old, new)
p = root / 'qubes-receive-updates'
t = p.read_text()
t = sub(t, "import os.path\n", "import os.path\nimport fcntl\n")
t = sub(t, 'updates_error_file = updates_dir + "/errors"\n',
 'updates_error_file = updates_dir + "/errors"\n'
 '# Signing keys of the repositories qubes-dom0-update uses; it removes this\n'
 '# file when it no longer expects packages\n'
 'updates_keyring = updates_dir + "/keyring.asc"\n')
t = sub(t, """        exit(1)
    # Clean old packages
""", """        exit(1)
    try:
        keyring_fd = os.open(updates_keyring, os.O_RDONLY)
        fcntl.flock(keyring_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except FileNotFoundError:
        print('No dom0 update in progress', file=sys.stderr)
        exit(1)
    except BlockingIOError:
        print('Another update transfer is in progress', file=sys.stderr)
        exit(1)
    # qubes-dom0-update removes the keyring under this lock when it is done
    if os.fstat(keyring_fd).st_nlink == 0:
        print('No dom0 update in progress', file=sys.stderr)
        exit(1)
    # Clean old packages
""")
t = sub(t, """                suffix='.UNTRUSTED') as tmp_dir:
            subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
""", """                suffix='.UNTRUSTED') as tmp_dir, \\
                tempfile.TemporaryDirectory() as keys_dir:
            # rpmkeys -K below trusts only the keys in this database
            subprocess.check_call(('rpmkeys', '--dbpath', keys_dir,
                                   '--import', '--', updates_keyring))
            subprocess.check_call(["/usr/libexec/qubes/qfile-dom0-unpacker",
""")
t = sub(t, """                rpm_argv = ("rpmkeys", "-K", "--define=_pkgverify_level all",
""", """                rpm_argv = ("rpmkeys", "-K", "--dbpath", keys_dir,
                            "--define=_pkgverify_level all",
""")
p.write_text(t)

p = root / 'qubes-dom0-update'
t = p.read_text()
t = sub(t, "PKGS=()\n", "PKGS=()\nREPO_OPTS=()\n")
t = sub(t, """        --disablerepo=*)
            UPDATEVM_OPTS+=( "$1" )
            QVMTEMPLATE_OPTS+=( "$1" )
""", """        --disablerepo=*)
            REPO_OPTS+=( "$1" )
            UPDATEVM_OPTS+=( "$1" )
            QVMTEMPLATE_OPTS+=( "$1" )
""")
t = sub(t, "rm -f /var/lib/qubes/updates/errors\n", r"""rm -f /var/lib/qubes/updates/errors

# qubes-receive-updates accepts packages only while this file exists, and only
# if one of the keys in it signed them
UPDATES_KEYRING=/var/lib/qubes/updates/keyring.asc
rm -f -- "$UPDATES_KEYRING"

# Write the signing keys of the repositories enabled for this run there
export_repo_keys() {
    local url keys=()
    while read -r url; do
        if [[ "$url" = file:///* ]] && [ -r "${url#file://}" ]; then
            keys+=( "${url#file://}" )
        else
            echo "WARNING: cannot use signing key $url" >&2
        fi
    done < <(dnf -q --setopt=reposdir=/etc/yum.repos.d "${REPO_OPTS[@]}" \
            --dump-repo-config='*' | awk '
        /^======== / { if (enabled) printf "%s", urls; enabled = 0; urls = "" }
        $1 == "enabled" && $2 == "=" { enabled = ($3 == "1") }
        $1 == "gpgkey" && $2 == "=" {
            n = split(substr($0, index($0, "=") + 1), k, /[ ,]+/)
            for (i = 1; i <= n; i++) if (k[i] != "") urls = urls k[i] "\n"
        }
        END { if (enabled) printf "%s", urls }' | sort -u)
    if [ "${#keys[@]}" -eq 0 ]; then
        echo "ERROR: cannot find signing keys of the enabled repositories" >&2
        return 1
    fi
    cat -- "${keys[@]}" > "$UPDATES_KEYRING"
}
""")
t = sub(t, """

if [ "$PROGRESS_REPORTING" == "1" ] && [ "$OLD_VERSION" == "0" ]; then
""", """
if [ "$REMOTE_ONLY" != 1 ]; then
    trap 'rm -f -- "$UPDATES_KEYRING"' EXIT
    export_repo_keys || exit 1
fi

if [ "$PROGRESS_REPORTING" == "1" ] && [ "$OLD_VERSION" == "0" ]; then
""")
t = sub(t, """while pidof -x qubes-receive-updates >/dev/null; do sleep 0.5; done
""", """while pidof -x qubes-receive-updates >/dev/null; do sleep 0.5; done
# Stop accepting packages, after a transfer that is still running
flock "$UPDATES_KEYRING" rm -f -- "$UPDATES_KEYRING"
""")
p.write_text(t)
print("edited")
