#!/bin/bash
## Re-run the checks of this patch bundle against clean clones.
## Usage: QUBES_REPOS_DIR=/path/to/clones ./verify.sh
## The directory holds clones of qubes-desktop-linux-menu,
## qubes-desktop-linux-common, whonix-firewall, qubes-app-yubikey,
## qubes-core-admin-client, qubes-core-qrexec, qubes-desktop-linux-manager
## and qubes-linux-utils. Needs root (private mount namespaces), xvfb-run,
## rpmbuild, shellcheck, black, pylint and nft.
set -o errexit
set -o nounset
set -o pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-menu-whonix-yk.XXXXXX)"
trap 'rm -rf -- "${RUN}"' EXIT

export GIT_COMMITTER_NAME="verify"
export GIT_COMMITTER_EMAIL="verify@example.invalid"
export GIT_CONFIG_GLOBAL=/dev/null
export GIT_CONFIG_SYSTEM=/dev/null

if [ "$(id -u)" != 0 ]; then
  printf '%s\n' "verify.sh needs root" >&2
  exit 1
fi

section() {
  printf '\n== %s\n' "$*"
}

## Clone a repository at its base commit. "base" leaves it as is, "tests"
## adds only the test files of the patches, "all" applies every patch.
prepare() {
  local repo="${1}" mode="${2}" dest="${3}"
  local base patch
  base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["base"])' \
    "${OUT}/trees.json" "${repo}")"
  git clone --quiet --no-hardlinks "${REPOS_DIR}/${repo}" "${dest}"
  git -C "${dest}" checkout --quiet --detach "${base}"
  case "${mode}" in
    base) ;;
    tests)
      find "${OUT}/patches/${repo}" -name '*.patch' | sort | while read -r patch; do
        git -C "${dest}" am --quiet "${patch}"
      done
      ## Put every file that is not a test back to its base state.
      git -C "${dest}" diff --name-only "${base}" HEAD \
        | grep -v -E '(^|/)(tests?|test-output)(/|\.py$)|(^|/)test_[^/]*$' \
        | xargs --no-run-if-empty git -C "${dest}" checkout --quiet "${base}" --
      ;;
    all)
      find "${OUT}/patches/${repo}" -name '*.patch' | sort | while read -r patch; do
        git -C "${dest}" am --quiet "${patch}"
      done
      ;;
  esac
}

check_tree() {
  local repo="${1}" dest="${2}" expected actual
  expected="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["tree"])' \
    "${OUT}/trees.json" "${repo}")"
  actual="$(git -C "${dest}" rev-parse 'HEAD^{tree}')"
  if [ "${expected}" = "${actual}" ]; then
    printf '%s: patched tree matches trees.json\n' "${repo}"
  else
    printf '%s: patched tree DIFFERS from trees.json\n' "${repo}"
  fi
}

## ---- qubes-desktop-linux-menu
menu_tests() {
  (
    cd "${1}"
    PYTHONPATH="${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-desktop-linux-manager:${REPOS_DIR}/qubes-core-qrexec:." \
      xvfb-run -a python3 -m pytest -q -p no:cacheprovider \
      qubes_menu/tests qubes_menu_settings \
      --ignore=qubes_menu/tests/test_appmenu.py 2>&1 \
      | grep -E '^FAILED|passed|failed' | sed -e 's/ - .*//' || true
  )
}

section "qubes-desktop-linux-menu: base with the new tests"
prepare qubes-desktop-linux-menu tests "${RUN}/menu-tests"
menu_tests "${RUN}/menu-tests"
section "qubes-desktop-linux-menu: patched"
prepare qubes-desktop-linux-menu all "${RUN}/menu"
check_tree qubes-desktop-linux-menu "${RUN}/menu"
menu_tests "${RUN}/menu"
(cd "${RUN}/menu" && black -l80 --check qubes_menu qubes_menu_settings 2>&1 | tail -n 1)

## ---- qubes-desktop-linux-common
common_tests() {
  (
    cd "${1}"
    PYTHONPATH="${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-linux-utils/imgconverter:." \
      python3 -m unittest qubesappmenus.tests 2>&1 \
      | grep -E '^(FAIL|ERROR|Ran|OK|FAILED)' | sed -e 's/ (.*//' || true
  )
}

section "qubes-desktop-linux-common: base with the new tests"
prepare qubes-desktop-linux-common tests "${RUN}/common-tests"
common_tests "${RUN}/common-tests"
section "qubes-desktop-linux-common: patched"
prepare qubes-desktop-linux-common all "${RUN}/common"
check_tree qubes-desktop-linux-common "${RUN}/common"
common_tests "${RUN}/common"
(cd "${RUN}/common" && PYTHONPATH="${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-linux-utils/imgconverter:." \
  python3 -m pylint qubesappmenus 2>&1 | grep -E 'rated at' || printf 'pylint qubesappmenus: no messages\n')

## ---- whonix-firewall
section "whonix-firewall: base with the new tests, dry-run suite"
prepare whonix-firewall tests "${RUN}/wf-tests"
"${OUT}/harnesses/whonix-dry-run.sh" "${RUN}/wf-tests" "${RUN}/wf-tests-out" 2>&1 \
  | grep -E 'FAIL|Results' | sed -e 's/^[^ ]* //' || true
section "whonix-firewall: patched, dry-run suite with nft --check"
prepare whonix-firewall all "${RUN}/wf"
check_tree whonix-firewall "${RUN}/wf"
"${OUT}/harnesses/whonix-dry-run.sh" "${RUN}/wf" "${RUN}/wf-out" 2>&1 \
  | grep -E 'FAIL|Results' | sed -e 's/^[^ ]* //' || true
if diff -q "${RUN}/wf-out/workstation-ip-list-cidr.nft" \
  "${RUN}/wf/test-output/new/workstation-ip-list-cidr.nft" >/dev/null; then
  printf 'committed workstation-ip-list-cidr.nft matches the generated one\n'
else
  printf 'committed workstation-ip-list-cidr.nft DIFFERS from the generated one\n'
fi
grep -E 'ip6? daddr .*(198.51.100|2001:db8)' "${RUN}/wf-out/workstation-ip-list-cidr.nft" \
  | sed -e 's/^add rule inet filter output //'
section "whonix-firewall: enable-firewall in a Qubes TemplateVM, base"
prepare whonix-firewall base "${RUN}/wf-base"
"${OUT}/harnesses/enable-firewall-templatevm.sh" "${RUN}/wf-base"
section "whonix-firewall: enable-firewall in a Qubes TemplateVM, patched"
"${OUT}/harnesses/enable-firewall-templatevm.sh" "${RUN}/wf"
bash -n "${RUN}/wf/usr/bin/whonix-workstation-firewall" \
  && bash -n "${RUN}/wf/usr/libexec/whonix-firewall/enable-firewall" \
  && printf 'bash -n: changed scripts parse\n'

## ---- qubes-app-yubikey
section "qubes-app-yubikey: base"
prepare qubes-app-yubikey base "${RUN}/yk-base"
python3 "${OUT}/harnesses/yk-auth-harness.py" "${RUN}/yk-base"
"${OUT}/harnesses/rpm-yk-keys-modes.sh" "${RUN}/yk-base"
section "qubes-app-yubikey: patched"
prepare qubes-app-yubikey all "${RUN}/yk"
check_tree qubes-app-yubikey "${RUN}/yk"
python3 "${OUT}/harnesses/yk-auth-harness.py" "${RUN}/yk"
"${OUT}/harnesses/rpm-yk-keys-modes.sh" "${RUN}/yk"
(cd "${RUN}/yk" && shellcheck bin/yk-auth && printf 'shellcheck bin/yk-auth: clean\n')
