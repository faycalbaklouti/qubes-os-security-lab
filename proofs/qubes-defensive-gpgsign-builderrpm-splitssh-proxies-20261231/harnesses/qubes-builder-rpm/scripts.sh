#!/bin/bash
# Runs five pieces of qubes-builder-rpm on small inputs: scripts/generate-spec
# with scripts/generate-changelog, the srpm_packages function of
# Makefile.rpmbuilder, exist_url() and sanitize() of scripts/functions.sh, and
# scripts/prepare-chroot-base.
#
# The changelog is made from git commits, author names and the URL of the
# repository. rpm expands macros in %changelog, so a % in one of them must
# reach the spec as %%.
#
# usage: scripts.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-builder-rpm. It is only read.
#   GROUP is one of
#     changelog  a % in a commit subject, an author name or the URL
#     srpm       the package list of an SRPM
#     exist      exist_url() against a local web server and proxy
#     sanitize   file names from a Fedora "sources" file
#     chroot     the temporary files of prepare-chroot-base for CentOS Stream
#     all        every group (default)
#
# Needs git, gawk, rpm, rpmbuild, rpm2cpio, cpio, make, wget, curl and python3.
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"
tmp="$(mktemp -d)" || exit 2
server_pid=
cleanup() {
    [[ -n "$server_pid" ]] && kill "$server_pid" 2> /dev/null
    rm -rf "$tmp"
}
trap cleanup EXIT
export HOME="$tmp/home" LC_ALL=C GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
mkdir "$HOME"

failures=0
check() {
    local name="$1" want="$2" got="$3"
    if [[ "$got" == "$want" ]]; then
        echo "PASS $name"
    else
        echo "FAIL $name: got \"$got\", want \"$want\""
        failures=$((failures + 1))
    fi
}
exists() { if [[ -e "$1" ]]; then echo yes; else echo no; fi; }

cat > "$tmp/pkg.spec.in" <<'EOF'
Name: pkg
Version: @VERSION@
Release: 1
Summary: t
License: GPL
BuildArch: noarch
%description
t
%changelog
@CHANGELOG@
EOF

# make_spec DIR AUTHOR SUBJECT URL: a repository DIR/src with a normal commit
# and a commit by AUTHOR with SUBJECT, whose origin is URL, and the spec
# DIR/out.spec that generate-spec makes from it
make_spec() {
    local dir="$tmp/$1"
    mkdir -p "$dir/src"
    (
        cd "$dir/src" || exit 1
        git init -q .
        git config user.email dev@example.invalid
        git config user.name Dev
        git config commit.gpgsign false
        echo 1 > version
        git add version
        git commit -q -m 'normal change'
        git config user.name "$2"
        echo x > f
        git add f
        git commit -q -m "$3"
        git remote add origin "$4"
    ) || return 1
    cp "$tmp/pkg.spec.in" "$dir/pkg.spec.in"
    sh "$checkout/scripts/generate-spec" "$dir/src" "$dir/pkg.spec.in" "$dir/out.spec" > /dev/null
}
# rpm_status SPEC: the status of rpm when it reads the spec
rpm_status() {
    rpm -q --qf '%{NAME}' --specfile "$1" > /dev/null 2>&1
    echo $?
}

group_changelog() {
    local url=https://example.invalid/repo markers="$tmp/markers"
    mkdir "$markers"

    make_spec subject Dev "run %(touch $markers/subject) here" "$url"
    check "a % in a subject: rpm reads the spec" "0" "$(rpm_status "$tmp/subject/out.spec")"
    check "%(...) in a subject is not run" "no" "$(exists "$markers/subject")"
    check "a % in a subject stays in the changelog" "- run %(touch $markers/subject) here" \
        "$(rpm -q --changelog --specfile "$tmp/subject/out.spec" 2> /dev/null | grep '^- run ')"

    make_spec author "Dev %(touch $markers/author)" 'a change' "$url"
    check "a % in an author name: rpm reads the spec" "0" "$(rpm_status "$tmp/author/out.spec")"
    check "%(...) in an author name is not run" "no" "$(exists "$markers/author")"

    make_spec url Dev 'a change' "https://example.invalid/r%(touch $markers/url)"
    check "a % in the URL: rpm reads the spec" "0" "$(rpm_status "$tmp/url/out.spec")"
    check "%(...) in the URL is not run" "no" "$(exists "$markers/url")"

    make_spec unclosed Dev 'explain %define and %{nosuch' "$url"
    check "an unclosed %{ in a subject: rpm reads the spec" "0" "$(rpm_status "$tmp/unclosed/out.spec")"
    check "an unclosed %{ in a subject stays in the changelog" "- explain %define and %{nosuch" \
        "$(rpm -q --changelog --specfile "$tmp/unclosed/out.spec" 2> /dev/null | grep '^- explain ')"

    make_spec plain Dev 'a change' "$url"
    check "a plain commit: rpm reads the spec" "0" "$(rpm_status "$tmp/plain/out.spec")"
    check "a plain commit keeps its entry" "- a change" \
        "$(rpm -q --changelog --specfile "$tmp/plain/out.spec" 2> /dev/null | grep '^- a change')"
    check "the link to the full log is the first entry" "- For complete changelog see: $url" \
        "$(rpm -q --changelog --specfile "$tmp/plain/out.spec" 2> /dev/null | sed -n 2p)"
}

group_srpm() {
    local top="$tmp/top" src="$tmp/srpm-src" srpm out
    mkdir -p "$top" "$src"
    sed 's/@VERSION@/1/; /@CHANGELOG@/d' "$tmp/pkg.spec.in" > "$tmp/pkg.spec"
    rpmbuild --define "_topdir $top" -bs "$tmp/pkg.spec" > /dev/null 2>&1 || { echo "FAIL rpmbuild -bs"; failures=$((failures + 1)); return; }
    srpm="$top/SRPMS/pkg-1-1.src.rpm"
    (
        cd "$src" || exit 1
        git init -q .
        git config user.email dev@example.invalid
        git config user.name Dev
        git config commit.gpgsign false
        echo a > a
        git add a
        git commit -q -m init
    )
    # the function with the query format of Makefile-mock.rpmbuilder, run with
    # the query-spec and the rpm of this system
    sed -n '/^srpm_packages = /,/^unexport srpm_packages/p' "$checkout/Makefile.rpmbuilder" > "$tmp/function.mk"
    grep '^RPM_QUERY_FORMAT' "$checkout/Makefile-mock.rpmbuilder" > "$tmp/format.mk"
    cat > "$tmp/srpm.mk" <<EOF
ORIG_SRC := $src
OUTPUT_DIR := rpm
RPM_PLUGIN_DIR := $checkout/
DIST := fc41
include $tmp/format.mk
include $tmp/function.mk
\$(info [\$(call srpm_packages,$srpm)])
all:;
EOF
    mkdir "$tmp/tmpdir"
    out="$(TMPDIR="$tmp/tmpdir" make -s -f "$tmp/srpm.mk" 2> "$tmp/srpm.err")"
    check "srpm_packages returns the package list of the SRPM" "[rpm/pkg-1-1.noarch.rpm]" "$out"
    check "srpm_packages prints nothing on stderr" "" "$(cat "$tmp/srpm.err")"
    check "srpm_packages removes its temporary file" "" "$(ls -A "$tmp/tmpdir")"

    mkdir "$src/rpm"
    echo "from-list.rpm" > "$src/rpm/pkg-1-1.src.rpm.list"
    touch -d '+1 hour' "$src/rpm/pkg-1-1.src.rpm.list"
    out="$(make -s -f "$tmp/srpm.mk" 2> /dev/null)"
    check "srpm_packages reads a list file newer than the last commit" "[from-list.rpm]" "$out"
}

# exist_url_status URL [REPO_PROXY [HTTP_PROXY]]: "found" or "not found", as
# exist_url() of scripts/functions.sh answers for URL, with the variable
# REPO_PROXY set to its argument (empty is a value, no argument is unset) and
# http_proxy set to HTTP_PROXY, if given
exist_url_status() {
    (
        # shellcheck disable=SC1091
        source "$checkout/scripts/functions.sh"
        unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY REPO_PROXY
        if [[ $# -ge 2 ]]; then export REPO_PROXY="$2"; fi
        if [[ -n "${3:-}" ]]; then export http_proxy="$3"; fi
        if exist_url "$1" > /dev/null 2>&1; then echo found; else echo "not found"; fi
    )
}

group_exist() {
    local port
    # One server is the origin and the proxy: it answers a HEAD request for a
    # path that ends in /ok or /redirected (200), /noreason (200 without a
    # reason phrase), /redirect-ok and /redirect-missing (302 to /redirected and
    # to /missing) or anything else (404), and logs the request line. An absolute URL in the
    # request line is the form of a proxy request.
    mkfifo "$tmp/port"
    python3 - "$tmp/port" "$tmp/requests.log" <<'EOF' &
import http.server
import sys


class Handler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_HEAD(self):
        with open(sys.argv[2], "a") as log:
            log.write(self.requestline + "\n")
        path = self.path.split("?")[0]
        if path.endswith("/ok") or path.endswith("/redirected"):
            self.send_response(200)
        elif path.endswith("/noreason"):
            self.send_response(200, "")
        elif path.endswith("/redirect-ok"):
            self.send_response(302)
            self.send_header("Location", "/redirected")
        elif path.endswith("/redirect-missing"):
            self.send_response(302)
            self.send_header("Location", "/missing")
        else:
            self.send_response(404)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, *args):
        pass


server = http.server.ThreadingHTTPServer(("localhost", 0), Handler)
with open(sys.argv[1], "w") as fifo:
    fifo.write(str(server.server_port) + "\n")
server.serve_forever()
EOF
    server_pid=$!
    # opening the FIFO for reading and writing does not wait for the server
    exec 3<> "$tmp/port"
    if ! read -r -t 30 -u 3 port; then
        echo "FAIL the test web server did not start"
        failures=$((failures + 1))
        exec 3>&-
        return
    fi
    exec 3>&-
    : > "$tmp/requests.log"
    : > "$tmp/local-file"

    check "an existing file is found" "found" "$(exist_url_status "http://localhost:$port/ok")"
    check "a missing file is not found" "not found" "$(exist_url_status "http://localhost:$port/missing")"
    check "an answer without a reason phrase is a found file" "found" "$(exist_url_status "http://localhost:$port/noreason")"
    check "a redirect to an existing file is found" "found" "$(exist_url_status "http://localhost:$port/redirect-ok")"
    check "a redirect to an existing file is followed" "HEAD /redirected HTTP/1.1" \
        "$(grep -F ' /redirected ' "$tmp/requests.log" | head -n 1)"
    check "a redirect to a missing file is not found" "not found" "$(exist_url_status "http://localhost:$port/redirect-missing")"
    check "a file URL is not found" "not found" "$(exist_url_status "file://$tmp/local-file")"
    check "REPO_PROXY: a file that only the proxy answers for is found" "found" \
        "$(exist_url_status "http://localhost:1/ok" "http://localhost:$port")"
    check "REPO_PROXY: the request went to the proxy" "HEAD http://localhost:1/ok HTTP/1.1" \
        "$(grep -F 'localhost:1/' "$tmp/requests.log" | head -n 1)"
    check "an empty REPO_PROXY leaves http_proxy in use" "found" \
        "$(exist_url_status "http://localhost:2/ok" "" "http://localhost:$port")"
}

# sanitized NAME: sanitize() of scripts/functions.sh applied to NAME
# shellcheck disable=SC1091
sanitized() { ( source "$checkout/scripts/functions.sh" && sanitize "$1" ); }

group_sanitize() {
    check "an underscore stays" "boost_1_83_0.tar.bz2" "$(sanitized boost_1_83_0.tar.bz2)"
    check "plus signs stay" "libsigc++-3.0.7.tar.xz" "$(sanitized libsigc++-3.0.7.tar.xz)"
    check "a space becomes a dash" "a-b" "$(sanitized 'a b')"
    check "a slash becomes a dash" "..-x" "$(sanitized '../x')"
    check "repeated dashes become one" "a-b" "$(sanitized 'a--b')"
    check "other characters become a dash" "foo-bar" "$(sanitized 'foo@bar')"
    check "an empty string gives an empty string" "" "$(sanitized '')"
}

# prepare_chroot CASE [VAR=VALUE...]: runs prepare-chroot-base for CentOS
# Stream with a stand-in for dnf, rpm, rpmkeys, mount and mknod, and leaves the
# temporary files that the script made in $tmp/tmpdir
prepare_chroot() {
    local case_dir="$tmp/chroot-$1" bin
    shift
    bin="$case_dir/bin"
    mkdir -p "$bin" "$case_dir/install/tmp" "$case_dir/cache" "$case_dir/tmpdir"
    cat > "$bin/dnf" <<'EOF'
#!/bin/sh
for arg in "$@"; do
    case "$arg" in --destdir=*) touch "${arg#--destdir=}/core.rpm" ;; esac
done
EOF
    cat > "$bin/rpmkeys" <<'EOF'
#!/bin/sh
echo "-: digests signatures OK"
EOF
    printf '#!/bin/sh\nexit 0\n' > "$bin/rpm"
    printf '#!/bin/sh\necho Permissive\n' > "$bin/getenforce"
    printf '#!/bin/sh\nexit 0\n' > "$bin/mknod"
    printf '#!/bin/sh\nexit 0\n' > "$bin/mount"
    chmod +x "$bin"/*
    env "$@" PATH="$bin:$PATH" TMPDIR="$case_dir/tmpdir" \
        bash "$checkout/scripts/prepare-chroot-base" "$case_dir/install" centos-stream 9 "$case_dir/cache" \
        > "$case_dir/log" 2>&1
    echo $?
}
# leftovers CASE: the files that the script left in its temporary directory
leftovers() { find "$tmp/chroot-$1/tmpdir" -type f | wc -l; }

group_chroot() {
    local status
    status="$(prepare_chroot none)"
    check "no mirror: the script succeeds" "0" "$status"
    check "no mirror: no temporary file is left" "0" "$(leftovers none)"
    status="$(prepare_chroot centos CENTOS_MIRROR=https://mirror.example.invalid/centos)"
    check "a CentOS mirror: the script succeeds" "0" "$status"
    check "a CentOS mirror: no temporary file is left" "0" "$(leftovers centos)"
    status="$(prepare_chroot epel EPEL_MIRROR=https://mirror.example.invalid/epel)"
    check "an EPEL mirror: the script succeeds" "0" "$status"
    check "an EPEL mirror: no temporary file is left" "0" "$(leftovers epel)"
    status="$(prepare_chroot both CENTOS_MIRROR=https://mirror.example.invalid/centos EPEL_MIRROR=https://mirror.example.invalid/epel)"
    check "both mirrors: the script succeeds" "0" "$status"
    check "both mirrors: no temporary file is left" "0" "$(leftovers both)"
}

case "$group" in
    changelog | srpm | exist | sanitize | chroot) "group_$group" ;;
    all) group_changelog; group_srpm; group_exist; group_sanitize; group_chroot ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac

[[ "$failures" -eq 0 ]]
