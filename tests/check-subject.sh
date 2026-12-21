#!/usr/bin/env bash
set -euo pipefail

policy="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
validator="$policy/scripts/check-subject.sh"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
scopes="$work/scopes.txt"
empty="$work/empty.txt"
printf 'bar    shell bar\nsurface    shell surface\n' > "$scopes"
: > "$empty"

expect() {
    local expected="$1" status=0 output
    shift
    output=$("$@" 2>&1) || status=$?
    if [[ "$status" != "$expected" ]]; then
        printf 'Expected exit %s, got %s: %s\n%s\n' "$expected" "$status" "$*" "$output" >&2
        exit 1
    fi
}

expect 0 "$validator" "$scopes" 'feat: add a feature' 'fix(bar,surface)!: change the API'
expect 0 "$validator" "$empty" 'docs: document usage'
expect 1 "$validator" "$empty" 'fix(bar): change the bar'
expect 1 "$validator" "$scopes" 'fix(unknown): fix a problem'
expect 1 "$validator" "$scopes" 'unknown: do something'
expect 1 "$validator" "$scopes" 'fix(): fix a problem'
expect 1 "$validator" "$scopes" 'fix(bar,,surface): fix a problem'
expect 1 "$validator" "$scopes" 'fix(,bar): fix a problem'
expect 1 "$validator" "$scopes" 'fix(bar,): fix a problem'
expect 1 "$validator" "$scopes" 'fix(bar): исправить'
expect 1 "$validator" "$scopes" 'fix(bar):'
expect 1 "$validator" "$scopes" $'fix: \t'
expect 1 "$validator" "$scopes" $'fix: \r'
expect 1 "$validator" "$scopes" $'fix: \n'
expect 1 "$validator" "$scopes" $'fix: fix a problem\nanother line'
expect 2 "$validator" "$work/missing"
printf '%s\n' 'feat: add a feature' 'style(surface): format code' | expect 0 "$validator" "$scopes"
printf '%s\n' 'feat: add a feature' 'fix(unknown): fix a problem' | expect 1 "$validator" "$scopes"
printf '%s' 'feat: add a feature' | expect 0 "$validator" "$scopes"
printf '%s' 'invalid subject' | expect 1 "$validator" "$scopes"

message=$("$validator" "$scopes" 'fix(unknown): fix a problem' 2>&1 || true)
[[ "$message" == *'allowed: bar surface'* ]]
message=$("$validator" "$scopes" 'unknown: do something' 2>&1 || true)
[[ "$message" == *'allowed: feat fix '* ]]
message=$("$validator" "$empty" 'fix(bar): fix a problem' 2>&1 || true)
[[ "$message" == *'this repository has no scopes'* ]]

repo="$work/repo"
git init --quiet --initial-branch=master "$repo"
mkdir -p "$repo/.github" "$repo/tools/git-hooks"
cp "$scopes" "$repo/.github/scopes.txt"
git -C "$repo" add .github/scopes.txt
printf 'new    a new scope\n' > "$repo/.github/scopes.txt"
printf 'fix(bar): fix a problem\n\nBody\n' > "$work/message"
(cd "$repo" && expect 0 "$policy/hooks/commit-msg" "$work/message")
printf 'fix(new): fix a problem\n' > "$work/message"
(cd "$repo" && expect 1 "$policy/hooks/commit-msg" "$work/message")
git -C "$repo" add .github/scopes.txt
(cd "$repo" && expect 0 "$policy/hooks/commit-msg" "$work/message")
git -C "$repo" symbolic-ref HEAD refs/heads/feature/example
printf 'a work in progress\n' > "$work/message"
(cd "$repo" && expect 0 "$policy/hooks/commit-msg" "$work/message")

(cd "$repo" && expect 0 "$policy/hooks/pre-commit")
cat > "$repo/tools/git-hooks/pre-commit" <<'HOOK'
#!/usr/bin/env bash
exit 3
HOOK
chmod +x "$repo/tools/git-hooks/pre-commit"
(cd "$repo" && expect 3 "$policy/hooks/pre-commit")

echo 'Subject and hook tests passed.'
