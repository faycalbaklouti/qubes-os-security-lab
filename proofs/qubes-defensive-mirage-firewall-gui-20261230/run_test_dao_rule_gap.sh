#!/usr/bin/env bash
# Build and run test_dao_rule_gap.ml against the dao.ml of a qubes-mirage-firewall tree.
# usage: run_test_dao_rule_gap.sh TREE
# Needs podman and an image with OCaml, dune and pf-qubes (OCAML_IMAGE, built by verify.sh).
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
TREE="$(cd "${1:?usage: $0 TREE}" && pwd)"
IMAGE="${OCAML_IMAGE:-localhost/qubes-defensive-ocaml-test}"
podman run --rm -v "$TREE:/tree:ro" -v "$DIR:/work:ro" "$IMAGE" bash -lc '
  set -euo pipefail
  eval "$(opam env)" 2>/dev/null
  B=$(mktemp -d)
  cp /tree/dao.ml /tree/dao.mli /work/test_dao_rule_gap.ml "$B/"
  cd "$B"
  cat > xen_os.ml <<"SHIM"
module Xs = struct
  type client = unit
  type handle = unit
  let make () = Lwt.return ()
  let immediate () f = f ()
  let wait () f = f ()
  let directory () _ = Lwt.return []
  let read () _ = Lwt.return ""
end
SHIM
  cat > xs_protocol.ml <<"SHIM"
exception Enoent of string
exception Eagain
exception Error of string
SHIM
  cat > qubes.ml <<"SHIM"
module DB = struct
  module KeyMap = Map.Make (String)
  type t = string KeyMap.t
  let bindings t = t
  let after _ t = Lwt.return t
  let write _ _ _ = Lwt.return_unit
end
SHIM
  echo "(lang dune 3.0)" > dune-project
  cat > dune <<"EOF"
(executable
 (name test_dao_rule_gap)
 (libraries lwt lwt.unix logs fmt ipaddr macaddr cstruct domain-name pf-qubes))
EOF
  dune build ./test_dao_rule_gap.exe 2>&1
  ./_build/default/test_dao_rule_gap.exe
'
