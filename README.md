![bash_unit CI](https://github.com/pforret/pqy/actions/workflows/bash_unit.yml/badge.svg)
![Shellcheck CI](https://github.com/pforret/pqy/actions/workflows/shellcheck.yml/badge.svg)
![GitHub commit activity](https://img.shields.io/github/commit-activity/m/pforret/pqy)
![GitHub top language](https://img.shields.io/github/languages/top/pforret/pqy)
![GitHub Tag](https://img.shields.io/github/v/tag/pforret/pqy)

![](assets/unsplash.quantum.jpg)

# pqy: PostQuantumYourself

> Is this machine still safe after the December 2026 cryptography news?

`pqy` audits your SSH keys and config, SSH and TLS key exchange, OpenSSL, nginx, apache and
certbot, plus any domains and SSH hosts you name. It writes a .md Markdown report. Each finding gets a
🟢 / 🟡 / 🔴 flag, a copy-paste fix and dated citations explaining why.

```bash
./pqy.sh audit                                   # this machine only, no network
./pqy.sh -d example.com,shop.example.com audit   # + TLS chain & key exchange of these domains
./pqy.sh -s myserver,github.com ssh              # + SSH key exchange negotiated with these hosts
./pqy.sh -o report.md web                        # only OpenSSL / nginx / apache / certbot
```

## Why now?

In one week, three things happened:

| Date | What happened |
|---|---|
| 2026-12-02 | The **NSA** (advisory PP-26-4956) told national security systems to speed up the move to post-quantum cryptography and to inventory every elliptic curve except P-384/P-521. That list includes P-256 and Curve25519 (Ed25519/X25519). |
| 2026-12-03 | **Google Chrome** announced it will stop trusting CA keys that use ECDSA P-256, starting **2027-03-15**. About a quarter of November's certificates were signed by such CAs. |
| 2026-12-05 | **Anthropic and OpenAI** said their unreleased models found weaknesses in "some of the cryptography that protects the internet", without naming an algorithm. |

No public break of P-256 or Curve25519 has been shown. pqy separates "on a list" (🟡) from
"broken now or by a hard deadline" (🔴). Summaries and links are in [`docs/news/`](docs/news/index.md).
Algorithm background is in [`docs/pki/algorithms.md`](docs/pki/algorithms.md).

## Installation

### With [basher](https://github.com/basherpm/basher) (recommended)

```bash
basher install pforret/pqy     # clones to ~/.basher/cellar/packages/pforret/pqy, links `pqy`
pqy check                      # shows options and whether the required programs are present
pqy audit
```

To update: `basher upgrade pforret/pqy` (or `pqy update`). To remove: `basher uninstall pforret/pqy`.

### With git

```bash
git clone https://github.com/pforret/pqy.git
cd pqy
./pqy.sh check        # shows options and whether the required programs are present
./pqy.sh install      # optional: puts `pqy` on your PATH (symlink) with shell completion
```

Requirements:

- bash ≥ 4 (on macOS: `brew install bash`; the system bash 3.2 is too old)
- `ssh` / `ssh-keygen` (OpenSSH) and `openssl`
- OpenSSL ≥ 3.5 on the PATH, to probe whether a domain negotiates `X25519MLKEM768`.
  Older versions or LibreSSL still audit everything else.

## Usage

```
pqy [-h] [-Q] [-V] [-f] [-o <output>] [-d <domains>] [-s <ssh_hosts>] [-S <sources>] <action>
```

| Action | What it checks |
|---|---|
| `audit` | everything below (`ssh` + `web` + `tls` when `-d` is given) |
| `ssh` | SSH user keys, `~/.ssh/config`, client key exchange, `/etc/ssh` server config, and the hosts in `-s` |
| `web` | OpenSSL (PATH, nginx, apache), nginx/apache TLS groups, certbot certificates |
| `tls` | certificate chain and negotiated key exchange of the domains in `-d` (needs `-d`) |
| `check` / `env` | show the current option values / print an example `.env` |
| `install` / `update` | install on the PATH / `git pull` the latest version |

| Option | Meaning |
|---|---|
| `-o`, `--output` | report file (default: `pqy-<host>-<yyyymmdd>.md` in the current folder) |
| `-d`, `--domains` | comma-separated domains to check over TLS (**network, opt-in**) |
| `-s`, `--ssh_hosts` | comma-separated SSH hosts to probe for the negotiated key exchange (**network, opt-in**) |
| `-S`, `--sources` | citation table (default: `sources.tsv` next to the script) |
| `-Q` / `-V` | quiet / verbose |

The defaults can go in a `.env` or `.pqy.env` file in the script folder or the current folder.
See [`.env.example`](.env.example):

```bash
domains=example.com,example.org
ssh_hosts=myserver
output=pqy-report.md
```

The terminal only shows progress and the counts:

```
✅  9 🟢 / 12 🟡 / 0 🔴 → pqy-myhost-20261206.md
```

## The report

Each report starts with the date, the system (OS, OpenSSH, OpenSSL versions), a summary count and
a short background. Then comes one table per section:

```markdown
## SSH client keys

| | Item | Finding | Fix |
|---|---|---|---|
| 🟡 | id_ed25519.pub (ED25519 256) | 256-bit curve (Ed25519): flagged by the NSA inventory list; no public attack is known [^nsa-pp-26-4956] (2026-12-02) | keep it for now, but also authorize a non-256-bit-curve key on your servers: ssh-keygen -t ecdsa -b 384 (or -t rsa -b 4096) |
| 🟢 | id_rsa.pub (RSA 3072) | RSA-3072: RSA is not named in the advisory; RSA-3072 is the recommended size [^valsorda-nsa] (2026-12-02) | – |

## SSH client config

| | Item | Finding | Fix |
|---|---|---|---|
| 🟡 | Host myserver | `PubkeyAcceptedAlgorithms +ssh-rsa` re-enables RSA/SHA-1 signatures (disabled by default since OpenSSH 8.8) [^openssh-88] (2021-09-26) | remove it once the server supports rsa-sha2-256/512 or an Ed25519/ECDSA key |
```

The citations become footnotes at the end of the report, each with its publisher, title, URL and
publication date.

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

What the flags mean:

- 🔴 **broken now, or by a hard deadline** (such as the Chrome cutoff). Fix this first.
- 🟡 **flagged or weaker than recommended**: on the NSA inventory list (every curve except
  P-384/P-521) or below current recommendations, with no known public attack. Plan a fallback.
- 🟢 **fine** by everything published so far.

## Principles

- **Read-only.** pqy never changes keys or configs and never calls sudo. Fixes are copy-paste
  suggestions. A check that needs root becomes a 🟡 "run with sudo for details" row.
- **Local by default.** It only uses the network for the domains (`-d`) and SSH hosts (`-s`) you
  name. SSH probes turn off every authentication method and never write to `known_hosts`, so
  no key or password is ever offered.
- **Every claim is dated.** Citations live in [`sources.tsv`](sources.tsv). The report shows the
  publication date next to every citation. It warns when the sources were last checked more than
  90 days ago, because this topic moves fast.

## Refreshing the sources

`sources.tsv` is tab-separated: `id, published, checked, publisher, title, url`. `published` is
`YYYY-MM-DD`, or `YYYY-MM` when only the month is known.

To refresh it, re-open each URL, fix titles and dates, set `checked` to today, and add new rows with
a short id. Checks refer to sources by id. The test suite fails on unknown ids and on undated rows.

## Development

```bash
shellcheck pqy.sh tests/*.sh
cd tests && bash_unit test_pqy.sh     # brew install bash_unit
```

The tests generate their own keys, certificate chains and config files in a temp folder, and
they need no network. CI runs shellcheck and bash_unit on every push
([`.github/workflows/`](.github/workflows)). Changes are listed in [`CHANGELOG.md`](CHANGELOG.md).

## Acknowledgements

- Script created with [bashew](https://github.com/pforret/bashew)
- Analysis that shaped the 🟡/🔴 split: Filippo Valsorda, "What to Make of the NSA Advisory" (2026-12-02)

## License

[MIT](LICENSE) © 2026 pforret
