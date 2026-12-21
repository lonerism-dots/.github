# Lonerism GitHub

Shared contribution checks, Git hooks, templates and workflows for Lonerism repositories.

Keep this repository alongside the component repositories. Commit the component's `.github/scopes.txt` before enabling the hooks. From a component repository, run:

```sh
git config --local core.hooksPath ../.github/hooks
```

The shared checkout must remain at that path. Git skips the hooks if it is missing.

Each repository declares its allowed scopes in `.github/scopes.txt`. An empty list allows subjects without a scope. The shared validator reads commit types from `types.txt`.

Run the shared checks and tests from the sibling `ci/` repository:

```sh
cargo ci -C .github/
cargo ci -T .github/
```
