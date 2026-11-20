#!/usr/bin/env bash
# Runs an addon's regression scripts (tests/**/*.lua.test) with a plain Lua 5.1 interpreter.
#
# The scripts stub the WoW client and load the addon's own files, so they are
# meant to be run from the addon root (loadfile paths are relative to it). Each
# script is one process: a non-zero exit status means a failed assertion.
#
# Usage: run-lua-tests.sh [test-file ...]
#   LUA_BIN                Interpreter to use (default: lua5.1, lua51 or luajit, in that order)
#   WOWADDON_TESTS_DIR     Directory searched for *.lua.test files (default: tests)
set -euo pipefail

LUA_BIN="${LUA_BIN:-}"
if [[ -z "$LUA_BIN" ]]; then
    for candidate in lua5.1 lua51 luajit; do
        if command -v "$candidate" >/dev/null 2>&1; then
            LUA_BIN="$candidate"
            break
        fi
    done
fi
if [[ -z "$LUA_BIN" ]] || ! command -v "$LUA_BIN" >/dev/null 2>&1; then
    printf 'A Lua 5.1 interpreter is required (lua5.1 or luajit). Install one or set LUA_BIN.\n' >&2
    exit 2
fi

if [[ "$#" -gt 0 ]]; then
    tests=("$@")
else
    tests_dir="${WOWADDON_TESTS_DIR:-tests}"
    tests=()
    if [[ -d "$tests_dir" ]]; then
        mapfile -d '' tests < <(find "$tests_dir" -type f -name '*.lua.test' -print0 | sort -z)
    fi
fi

if [[ "${#tests[@]}" -eq 0 ]]; then
    printf 'No *.lua.test files found; nothing to run.\n'
    exit 0
fi

in_actions=false
[[ "${GITHUB_ACTIONS:-}" == "true" ]] && in_actions=true

printf 'Running %d Lua test script(s) with %s\n' "${#tests[@]}" "$LUA_BIN"

failed=()
for test in "${tests[@]}"; do
    "$in_actions" && printf '::group::%s\n' "$test"
    status=0
    "$LUA_BIN" "$test" || status=$?
    "$in_actions" && printf '::endgroup::\n'
    if [[ "$status" -eq 0 ]]; then
        printf 'PASS %s\n' "$test"
    else
        printf 'FAIL %s (exit status %d)\n' "$test" "$status"
        "$in_actions" && printf '::error file=%s::Regression script failed (exit status %d)\n' "$test" "$status"
        failed+=("$test")
    fi
done

if [[ "${#failed[@]}" -gt 0 ]]; then
    printf '%d of %d Lua test script(s) failed.\n' "${#failed[@]}" "${#tests[@]}" >&2
    exit 1
fi
printf 'All %d Lua test script(s) passed.\n' "${#tests[@]}"
