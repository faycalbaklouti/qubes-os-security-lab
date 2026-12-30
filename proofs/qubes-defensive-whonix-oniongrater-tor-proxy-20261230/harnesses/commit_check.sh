#!/bin/bash
## Checks that every script of a checkout still parses: bash -n for a bash
## script, the Python parser for a Python script, and a YAML load for every
## profile of onion-grater. verify.sh runs it after each commit of a series.
##
## Usage: commit_check.sh TREE

cd "$1" || exit 1
status=0
while IFS= read -r file; do
   [ -f "${file}" ] && [ ! -L "${file}" ] || continue
   case "$(head -c 64 "${file}" | head -n 1)" in
      '#!/bin/bash'* | '#!/usr/bin/env bash'*)
         bash -n "${file}" || { echo "bash -n failed: ${file}"; status=1; }
         ;;
      '#!/usr/bin/python3'*)
         python3 -B -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "${file}" \
            || { echo "python failed: ${file}"; status=1; }
         ;;
   esac
   case "${file}" in
      usr/share/doc/onion-grater-merger/examples/*.yml)
         python3 -B -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "${file}" \
            || { echo "yaml failed: ${file}"; status=1; }
         ;;
   esac
done < <(git ls-files)
exit "${status}"
