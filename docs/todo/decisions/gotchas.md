# Gotchas

One line each, newest last. Start a line with `path/to/file:` and the fodo commands show it when that file is in your diff.

- 2026-12-06 pqy.sh: audit rows are separated by $PQY_FS (0x1F), not TAB, because bash 'read' collapses empty tab-separated fields
- 2026-12-06 bashew: 'bashew -f -n X project' creates and git-inits a NEW folder X; for an existing repo, generate into a scratch dir and copy the files
- 2026-12-06 pqy.sh (bashew lib): dies under set -u when $USER is unset (minimal containers); run with -e USER=root in docker
- 2026-12-06 sources.tsv: media.defense.gov, nsa.gov and thehackernews.com return HTTP 403 to curl/WebFetch (read them in a browser); nvlpubs.nist.gov works with curl
- 2026-12-06 docs/news/2026-12-01.nsa-immediate-actions-pq.md: the NSA advisory PDF (PP-26-4956) does not mention AI companies; that claim comes from the press statements
- 2026-12-06 pqy.sh: Os:tempfile called inside $(...) does not register the file for cleanup; files stay in /tmp/pqy until bashew's 1-day cleanup
- 2026-12-06 .github/workflows/shellcheck.yml: catthehacker/ubuntu:act-latest has no shellcheck (GitHub's ubuntu-latest does); keep the install-if-missing guard
- 2026-12-06 .github/workflows: on Apple-silicon Macs, act needs --container-architecture linux/amd64
- 2026-12-06 .github/workflows/bash_unit.yml: bash_unit moved to bash-unit/bash_unit and its install.sh cannot pin a version; CI downloads the v$BASH_UNIT_VERSION tag tarball instead
- 2026-12-06 pqy.sh: in a container without $USER, 'pqy.sh check' and the bash_unit suite still pass; the $USER failure is in another code path
- 2026-12-06 tests/test_pqy.sh: flag_of passes its pattern via awk -v, which eats backslashes; write a literal ( as [(] not \(
- 2026-12-06 sources.tsv: git-scm.com doc pages have no date; date them by 'last updated in <version>' and that release's date
- 2026-12-06 sources.tsv: raw.githubusercontent.com/git/git/master/Documentation/RelNotes/*.txt returns 404; use GitHub's 'Highlights from Git X' posts instead
- 2026-12-06 pqy.sh: pqy_git_patched checks upstream version numbers only; distro/Apple builds with backported fixes show a false red
