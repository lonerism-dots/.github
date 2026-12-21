#!/usr/bin/env bash
set -euo pipefail

if (($# == 0)); then
    echo "usage: check-subject.sh <scopes-file> [subject ...]" >&2
    exit 2
fi

scopes_file="$1"
shift
types_file="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/types.txt"
if [[ ! -f "$scopes_file" || ! -r "$scopes_file" || ! -f "$types_file" || ! -r "$types_file" ]]; then
    echo "check-subject.sh: cannot read the types or scopes file" >&2
    exit 2
fi
failures=0

fail() {
    echo "FAIL: $1" >&2
    failures=$((failures + 1))
}

names() {
    awk 'NF { print $1 }' "$1"
}

mapfile -t types < <(names "$types_file")
mapfile -t scopes < <(names "$scopes_file")
if ((${#types[@]} == 0)); then
    echo "check-subject.sh: no types in $types_file" >&2
    exit 2
fi

check() {
    local subject="$1" pattern='^([a-z]+)(\(([^)]*)\))?!?: [^[:space:]]' type scoped names list=() scope
    if [[ "$subject" == *$'\n'* || "$subject" == *$'\r'* || ! "$subject" =~ $pattern ]]; then
        fail "$subject: not <type>[(<scope>)][!]: <description>"
        return
    fi
    type="${BASH_REMATCH[1]}"
    scoped="${BASH_REMATCH[2]}"
    names="${BASH_REMATCH[3]}"
    IFS=, read -ra list <<<"$names"
    (IFS=$'\n'; grep -qxF -- "$type" <<< "${types[*]}") || fail "$subject: $type is not a type (allowed: ${types[*]})"
    if LC_ALL=C.UTF-8 grep -qP '(?=\p{L})\P{Latin}' <<<"$subject"; then
        fail "$subject: letters outside the Latin alphabet; write it in English"
    fi
    if [[ -n "$scoped" ]] && [[ -z "$names" || "$names" == ,* || "$names" == *, || "$names" == *,,* ]]; then
        fail "$subject: the parentheses hold an empty scope"
    fi
    for scope in "${list[@]}"; do
        [[ -n "$scope" ]] || continue
        if ((${#scopes[@]} == 0)); then
            fail "$subject: this repository has no scopes"
            break
        fi
        (IFS=$'\n'; grep -qxF -- "$scope" <<< "${scopes[*]}") || fail "$subject: $scope is not a scope (allowed: ${scopes[*]})"
    done
}

if (($# > 0)); then
    for subject in "$@"; do
        check "$subject"
    done
else
    while IFS= read -r subject || [[ -n "$subject" ]]; do
        check "$subject"
    done
fi

if ((failures > 0)); then
    echo "$failures checks failed" >&2
    exit 1
fi
echo "subject checks passed"
