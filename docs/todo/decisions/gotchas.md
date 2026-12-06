# Gotchas

One line each, newest last. Start a line with `path/to/file:` and the fodo commands show it when that file is in your diff.

- 2026-12-06 pqy.sh: audit rows are separated by $PQY_FS (0x1F), not TAB, because bash 'read' collapses empty tab-separated fields
- 2026-12-06 bashew: 'bashew -f -n X project' creates and git-inits a NEW folder X; for an existing repo, generate into a scratch dir and copy the files
- 2026-12-06 pqy.sh (bashew lib): dies under set -u when $USER is unset (minimal containers); run with -e USER=root in docker
