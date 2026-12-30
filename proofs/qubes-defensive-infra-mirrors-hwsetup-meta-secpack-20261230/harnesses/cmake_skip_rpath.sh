#!/bin/bash
# Tests the claim that SET(CMAKE_SKIP_RPATH TRUE) after ADD_LIBRARY() does not
# strip the RPATH of that library, which is how patch 0003 of qubes-librepo
# uses it. A small CMake project builds a shared library that links another
# one of the same build tree, once with the variable set before ADD_LIBRARY()
# and once after it, and reads the dynamic section of the result.
#
# Passes when both orders give a library without RPATH or RUNPATH, and the
# project without the variable gets one (so the test can tell the difference).
# The status is 0 when this holds, which means the claim is wrong.
WORK="$(mktemp -d "${TMPDIR:-/tmp}/skip-rpathXXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAILED=0

try() { # try NAME VARIABLE-LINE-BEFORE VARIABLE-LINE-AFTER EXPECT(none|set)
    local dir="$WORK/$1" got
    mkdir -p "$dir/a" "$dir/b"
    printf 'cmake_minimum_required(VERSION 3.10)\nproject(t C)\nadd_subdirectory(a)\nadd_subdirectory(b)\n' > "$dir/CMakeLists.txt"
    printf 'add_library(a SHARED a.c)\n' > "$dir/a/CMakeLists.txt"
    echo 'int a(void) { return 1; }' > "$dir/a/a.c"
    echo 'int a(void); int b(void) { return a(); }' > "$dir/b/b.c"
    printf '%s\nadd_library(b SHARED b.c)\ntarget_link_libraries(b a)\n%s\n' "$2" "$3" > "$dir/b/CMakeLists.txt"
    cmake -S "$dir" -B "$dir/build" > "$dir/log" 2>&1 && cmake --build "$dir/build" >> "$dir/log" 2>&1 \
        || { echo "FAIL $1: the project did not build"; tail -5 "$dir/log"; FAILED=$((FAILED + 1)); return; }
    if readelf -d "$dir/build/b/libb.so" | grep -q -E 'RPATH|RUNPATH'; then got=set; else got=none; fi
    if [ "$got" = "$4" ]; then echo "ok   $1: the library has $got RPATH, as expected"; else
        echo "FAIL $1: RPATH $got, expected $4"; FAILED=$((FAILED + 1))
    fi
}

try "variable not set" "" "" set
try "variable set before add_library" "SET(CMAKE_SKIP_RPATH TRUE)" "" none
try "variable set after add_library" "" "SET(CMAKE_SKIP_RPATH TRUE)" none

if [ "$FAILED" -eq 0 ]; then echo "all checks passed"; else echo "$FAILED check(s) failed"; fi
[ "$FAILED" -eq 0 ]
