![Changelog v1.0.0](https://img.shields.io/badge/CHANGELOG-v1.0.0-orange) 
# CHANGELOG
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]
### Added
- `pqy audit / ssh / tls / web`: post-quantum and P-256 audit of SSH keys, config and key exchange,
  sshd, OpenSSL, nginx, apache, certbot, TLS domains (`-d`) and SSH hosts (`-s`)
- markdown report with 🟢/🟡/🔴 flags, fixes and dated footnote citations from `sources.tsv`
- bash_unit tests with generated keys, certificate chains and configs
- citation `ecdlp-lhalf-2026`: the 2026-12-16 L[1/2] elliptic-curve discrete logarithm preprint, cited in the
  report background as an explicitly unverified watch item (it changes no 🟢/🟡/🔴 flag)
- citation `aaronson-ecdlp-comment` and `docs/pki/ecdlp-l-half-impact.md`: the scope of the L[1/2] claim if it
  were practical, and the arithmetic showing its own constant is slower than Pollard rho below ~392 bits

## [0.0.1] - 2026-12-06
### Added
- create pqy with [pforret/bashew](https://github.com/pforret/bashew)
