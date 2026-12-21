# Lonerism GitHub

Shared contribution checks, Git hooks, templates and workflows for Lonerism repositories.

Keep this repository alongside the component repositories. Commit the component's `.github/scopes.txt` before enabling the hooks. From a component repository, run:

```sh
git config --local core.hooksPath ../.github/hooks
```

The shared checkout must remain at that path. Git skips the hooks if it is missing.

The pre-commit hook runs the component's `tools/git-hooks/pre-commit` if it is executable. The commit-msg hook checks commit subjects on `master`.

## Commit subjects and pull request titles

Use `<type>[(<scope>)][!]: <description>` in English. The allowed types are listed in [types.txt](types.txt). Scopes are optional, but every scope used must be declared in the component's `.github/scopes.txt`. Separate multiple scopes with commas. Use `!` for a breaking change.

For example, `fix: handle an error` is valid in any repository. `feat(parser,output)!: change the output format` requires the component to declare the `parser` and `output` scopes.

Check a subject or title locally from the component repository:

```sh
../.github/scripts/check-subject.sh .github/scopes.txt 'fix: handle an error'
```

## Checks and tests

Add the workflow templates for the groups used by the component's CI manifest. Add the Check PR workflow to validate pull request titles with the shared policy.

Run the shared checks and tests from the sibling `ci/` repository:

```sh
cargo ci -C .github/
cargo ci -T .github/
```
