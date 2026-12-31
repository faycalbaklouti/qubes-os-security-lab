#!/bin/bash
# Runs the command that Ctrl-Shift-S of the disposable browser runs to move the
# downloads (the exec line of moveDownloads() in sb.js) in four download
# directories, and checks which downloads are copied and that the move ends
# the way it should:
#
#   ordinary         "a b.txt" and keep.txt
#   end-of-options   a download named "--", and keep.txt
#   ignore-symlinks  a download named "--ignore-symlinks", keep.txt, and a
#                    symlink to keep.txt
#   empty            no download: the move must fail
#
# /usr/lib/qubes/qvm-move-to-vm.kde is replaced by a stand-in for what
# qvm-copy-to-vm.gnome and qfile-agent of qubes-core-agent-linux b7b82087aaf3
# do with their arguments, and for nothing else:
#   1. qubes-fs-tree-check gets "--" before the arguments (qvm-copy-to-vm.gnome,
#      line 69), so all of them are paths. It stops with status 1 for a path
#      that does not exist (qubes-fs-tree-check.c, line 86), and the script
#      exits there.
#   2. qfile-agent gets no "--" (qvm-copy-to-vm.gnome, line 38). Its main()
#      reads "--ignore-symlinks" and "--" as options (qfile-agent.c, lines 86
#      to 97) and copies the basename of every other argument (lines 101 to
#      115). After --ignore-symlinks it leaves out symlinks (do_fs_walk() in
#      qubes-linux-utils fc2391371f38, qrexec-lib/pack.c, line 217).
#   3. When both worked, "rm -rf --" deletes the arguments (line 80).
# sb.js runs the command with "/bin/bash -lc", this script with "bash -c".
#
# usage: move-downloads.sh CHECKOUT
#   CHECKOUT is a checkout of qubes-app-split-browser. It is only read.
# Exit status: 0 if every case ends as it should, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT}"
sb_js="$checkout/vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js"
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT
export LC_ALL=C

command="$(grep -o 'exec /usr/lib/qubes/qvm-move-to-vm.kde [^"]*' "$sb_js")"
[[ -n "$command" ]] || { echo "FAIL no qvm-move-to-vm.kde command in sb.js"; exit 1; }
command="${command//\/usr\/lib\/qubes/$tmp/bin}"

mkdir "$tmp/bin"
cat > "$tmp/bin/qvm-move-to-vm.kde" <<'EOF'
#!/bin/bash
for arg in "$@"; do
    [[ -e "$arg" || -L "$arg" ]] || exit 1
done
trap '[[ $? == 0 ]] && rm -rf -- "$@"' EXIT
ignore_options=0
ignore_symlinks=0
for arg in "$@"; do
    if (( ! ignore_options )); then
        [[ "$arg" == --ignore-symlinks ]] && { ignore_symlinks=1; continue; }
        [[ "$arg" == -- ]] && { ignore_options=1; continue; }
    fi
    [[ -L "$arg" ]] && (( ignore_symlinks )) && continue
    printf '%s\n' "${arg##*/}" >> "$COPIED"
done
exit 0
EOF
chmod +x "$tmp/bin/qvm-move-to-vm.kde"

failures=0
pass() { echo "PASS $*"; }
fail() { echo "FAIL $*"; failures=$((failures + 1)); }

# run_case CASE DOWNLOAD...: a download named "link" is a symlink to keep.txt
run_case() {
    local case="$1" name status left
    shift
    rm -rf "$tmp/downloads"
    mkdir "$tmp/downloads"
    for name in "$@"; do
        if [[ "$name" == link ]]; then
            ln -s keep.txt "$tmp/downloads/$name"
        else
            printf '%s\n' "$name" > "$tmp/downloads/$name"
        fi
    done
    : > "$tmp/copied"
    (cd "$tmp/downloads" && COPIED="$tmp/copied" bash -c "$command")
    status=$?

    if (($# == 0)); then
        if ((status != 0)); then pass "$case: the move fails"; else fail "$case: the move succeeds"; fi
        return
    fi
    if ((status == 0)); then pass "$case: the move succeeds"; else fail "$case: the move fails with status $status"; fi
    for name in "$@"; do
        if grep -qxF -e "$name" "$tmp/copied"; then
            pass "$case: $name is copied"
        else
            fail "$case: $name is not copied"
        fi
    done
    left="$(find "$tmp/downloads" -mindepth 1 -printf '%f ')"
    if [[ -z "$left" ]]; then pass "$case: the downloads are removed"; else fail "$case: left in the downloads: $left"; fi
}

run_case ordinary 'a b.txt' keep.txt
run_case end-of-options -- keep.txt
run_case ignore-symlinks --ignore-symlinks keep.txt link
run_case empty

((failures == 0))
