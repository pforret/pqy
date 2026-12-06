# pqy: PostQuantumYourself

Is this machine still safe after the December 2026 cryptography news? `pqy` checks your SSH keys
and config, SSH and TLS key exchange, OpenSSL, nginx, apache and certbot, plus any domains and SSH
hosts you name. It writes a markdown report with 🟢 / 🟡 / 🔴 flags, a fix for each problem, and
dated citations explaining why.

```bash
./pqy.sh audit                                   # this machine only, no network
./pqy.sh -d example.com,shop.example.com audit   # + TLS chain & key exchange of these domains
./pqy.sh -s myserver,github.com ssh              # + SSH key exchange negotiated with these hosts
./pqy.sh -o report.md web                        # only OpenSSL / nginx / apache / certbot
```

The report goes to `pqy-<host>-<yyyymmdd>.md` (or the `-o` path). The terminal only shows the counts.

## What it checks

| Section | 🟢 | 🟡 | 🔴 |
|---|---|---|---|
| SSH user keys (`~/.ssh/*.pub`) | RSA ≥ 3072, ECDSA P-384/P-521 | Ed25519, ECDSA P-256, RSA 2048 | DSA, RSA < 2048 |
| SSH key set | at least one key that is not a 256-bit curve | only 256-bit-curve keys | – |
| SSH client key exchange | `mlkem768x25519-sha256` / `sntrup761x25519` available | – | no post-quantum key exchange |
| `~/.ssh/config` | no weakening overrides | `+ssh-rsa` (SHA-1) per Host | `KexAlgorithms` that drops post-quantum |
| SSH server (`/etc/ssh`) | post-quantum key exchange kept | config not readable, only Ed25519/P-256 host keys | `KexAlgorithms` that drops post-quantum |
| OpenSSL (PATH, nginx, apache) | ≥ 3.5 (X25519MLKEM768) | 3.0–3.4, LibreSSL | < 3.0 |
| nginx / apache curves | X25519MLKEM768 offered | no post-quantum group, no TLSv1.3 | – |
| certbot lineages | RSA, ECDSA P-384 | ECDSA P-256 (certbot default) | RSA < 2048 |
| TLS domain (`-d`) | no P-256 CA key, X25519MLKEM768 negotiated | P-256 leaf key, no post-quantum key exchange | P-256 CA key in the chain (Chrome blocks it from 2027-03-15) |
| SSH host (`-s`) | negotiated hybrid post-quantum key exchange | unreachable | classic key exchange |

🔴 means broken now or by a hard deadline. 🟡 means flagged by the NSA inventory list (every
curve except P-384/P-521) or weaker than recommended, without a known public attack. 🟢 means fine.

## Principles

- **Read-only.** pqy never changes keys or configs and never calls sudo. Fixes are copy-paste
  suggestions. Checks that need root become a 🟡 "run with sudo for details" row.
- **Local by default.** It only touches the network for domains (`-d`) and SSH hosts (`-s`) you
  name. SSH probes disable all authentication methods and do not write to `known_hosts`.
- **Every claim is dated.** Citations live in [`sources.tsv`](sources.tsv) (tab-separated:
  `id, published, checked, publisher, title, url`). `published` is `YYYY-MM-DD`, or `YYYY-MM`
  when only the month is known. The report shows the date next to every citation, and warns
  when the newest `checked` date is more than 90 days old.

## Refreshing the sources

Edit `sources.tsv` by hand: re-open each URL, fix titles/dates, set `checked` to today, and add new
rows with a short id. Checks refer to sources by id, and `tests/test_pqy.sh` fails on unknown ids
and undated rows.

## Development

```bash
shellcheck pqy.sh tests/*.sh
cd tests && bash_unit test_pqy.sh     # brew install bash_unit
```

Needs bash ≥ 4 (Homebrew bash on macOS), `ssh`/`ssh-keygen` and `openssl`. Probing X25519MLKEM768
needs OpenSSL ≥ 3.5 on the PATH.

## Acknowledgements

* script created with [bashew](https://github.com/pforret/bashew)

&copy; 2026 pforret
