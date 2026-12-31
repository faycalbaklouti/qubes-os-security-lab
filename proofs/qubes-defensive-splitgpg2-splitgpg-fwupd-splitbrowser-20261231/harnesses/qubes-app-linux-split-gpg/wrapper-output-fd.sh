#!/bin/bash
# Runs gpg-client-wrapper against a stub of qubes-gpg-client and checks where
# the output of "-o FILE" goes and what happens when it cannot be written.
#
# With --enable-special-filenames, gpg writes to file descriptor N for the
# name -&N, where N is a decimal number. Without the option, or for any other
# name such as -&foo or -&-, it writes to a file with that name. When gpg
# cannot open the output, it stops with an error and writes nothing.
#
# usage: wrapper-output-fd.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-app-linux-split-gpg. It is only read.
#   GROUP is one of
#     unchanged       cases that pass before and after the fixes
#     exec-failure    the output cannot be opened
#     special-output  the output is -&N
#     all             every group (default)
#
# The script copies gpg-client-wrapper and replaces the path of the sourced
# /etc/profile.d/qubes-gpg.sh with an empty file. Nothing else is changed.
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
: > "$tmp/qubes-gpg.sh"

cat > "$tmp/bin/qubes-gpg-client" <<'EOF'
#!/bin/bash
echo "client output"
echo "client error" >&2
EOF
chmod +x "$tmp/bin/qubes-gpg-client"

sed "s|/etc/profile.d/qubes-gpg.sh|$tmp/qubes-gpg.sh|" \
    "$checkout/gpg-client-wrapper" > "$tmp/gpg-client-wrapper"
chmod +x "$tmp/gpg-client-wrapper"

failures=0
# run_wrapper ARGS...: stdout of the wrapper goes to $tmp/stdout, stderr to
# $tmp/stderr, descriptor 5 to $tmp/fd5, and the working directory $tmp/cwd is
# empty. The status of the wrapper is in $rc.
run_wrapper() {
    rm -rf "$tmp/cwd" "$tmp/stdout" "$tmp/stderr" "$tmp/fd5"
    mkdir "$tmp/cwd"
    : > "$tmp/fd5"
    (cd "$tmp/cwd" && PATH="$tmp/bin:$PATH" "$tmp/gpg-client-wrapper" "$@" \
        > "$tmp/stdout" 2> "$tmp/stderr" 5> "$tmp/fd5")
    rc=$?
}
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}
files_in_cwd() { (cd "$tmp/cwd" && printf '%s ' *); }
status_word() { if [[ "$rc" -ne 0 ]]; then echo "fails"; else echo "succeeds"; fi; }

group_unchanged() {
    run_wrapper -o '-&5' --export
    check "-o -&5 without the option writes to a file" "client output" \
        "$(cat "$tmp/cwd/-&5" 2>/dev/null)"
    check "-o -&5 without the option leaves descriptor 5 empty" "" "$(cat "$tmp/fd5")"

    run_wrapper --enable-special-filenames -o out.txt --export
    check "-o out.txt writes to the file" "client output" \
        "$(cat "$tmp/cwd/out.txt" 2>/dev/null)"

    run_wrapper --enable-special-filenames -o - --export
    check "-o - writes to stdout" "client output" "$(cat "$tmp/stdout")"

    run_wrapper --enable-special-filenames -o '-&foo' --export
    check "-o -&foo writes to a file with that name" "client output" \
        "$(cat "$tmp/cwd/-&foo" 2>/dev/null)"
    check "-o -&foo leaves stderr alone" "client error" "$(cat "$tmp/stderr")"
    check "-o -&foo creates only that file" "-&foo " "$(files_in_cwd)"

    run_wrapper --enable-special-filenames -o '-&-' --export
    check "-o -&- writes to a file with that name" "client output" \
        "$(cat "$tmp/cwd/-&-" 2>/dev/null)"
}

group_exec_failure() {
    run_wrapper -o "$tmp/no/such/dir/out" --export
    check "-o in a missing directory fails" "fails" "$(status_word)"
    check "-o in a missing directory prints no output" "" "$(cat "$tmp/stdout")"
}

group_special_output() {
    run_wrapper --enable-special-filenames -o '-&5' --export
    check "-o -&5 writes to descriptor 5" "client output" "$(cat "$tmp/fd5")"
    check "-o -&5 creates no file" "* " "$(files_in_cwd)"

    run_wrapper --enable-special-filenames --output='-&5' --export
    check "--output=-&5 writes to descriptor 5" "client output" "$(cat "$tmp/fd5")"
    check "--output=-&5 creates no file" "* " "$(files_in_cwd)"

    run_wrapper --enable-special-filenames -o '-&9' --export
    check "-o -&9 on a closed descriptor fails" "fails" "$(status_word)"
    check "-o -&9 on a closed descriptor prints no output" "" "$(cat "$tmp/stdout")"
    check "-o -&9 on a closed descriptor creates no file" "* " "$(files_in_cwd)"
}

case "$group" in
    unchanged) group_unchanged ;;
    exec-failure) group_exec_failure ;;
    special-output) group_special_output ;;
    all) group_unchanged; group_exec_failure; group_special_output ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
