# Cryptographic algorithms: post-quantum status (as of 2026-12-16)

This is a reference list of the symmetric and asymmetric algorithms used in PKI, TLS and SSH. For
each one it gives the status after the December 2026 news (see [../news/index.md](../news/index.md)).
**pqy** uses the same 🟢/🟡/🔴 verdicts as the last column.

- 🟢 fine / recommended
- 🟡 flagged by the NSA inventory list (2026-12-02) or weaker than recommended, but no public attack
- 🔴 broken, deprecated, or hit by a hard deadline (e.g. Chrome 2027-03-15)

Sources, all dated, are listed at the bottom: **[NSA26]** (whose appendix holds the CNSA 2.0/1.0 tables), **[IR8547]**, **[CHROME]**, **[FIPS203]**, …

## Symmetric ciphers, MACs and hashes

Quantum computers (Grover's algorithm) roughly halve the effective key strength of these. A
256-bit key gives about 128-bit security against a quantum attacker. None of the December 2026
news concerns symmetric crypto.

| Algorithm | Type | Used in | Status | pqy |
|---|---|---|---|---|
| AES-256 (GCM/CTR) | block cipher | TLS, SSH, disk | required by CNSA 2.0 and 1.0 (256-bit keys) [NSA26] | 🟢 |
| AES-128 (GCM) | block cipher | TLS default | about 64-bit vs Grover in theory; considered fine for general use, but not CNSA | 🟢 |
| ChaCha20-Poly1305 | stream cipher + MAC | TLS 1.3, SSH | 256-bit key, fine; not in CNSA | 🟢 |
| 3DES / DES | block cipher | legacy | disallowed (64-bit block, Sweet32) | 🔴 |
| RC4 | stream cipher | legacy | broken | 🔴 |
| SHA-384 / SHA-512 | hash | signatures, HMAC | SHA-384 or SHA-512 required by CNSA 2.0 [NSA26] | 🟢 |
| SHA-256 | hash | everywhere | fine for general use | 🟢 |
| SHA-3 / SHAKE | hash / XOF | ML-KEM, ML-DSA, SLH-DSA internals | fine | 🟢 |
| SHA-1 | hash | legacy `ssh-rsa` signatures | collisions practical; disabled by default since OpenSSH 8.8 [SSH88]; disallowed in FIPS modules after 2030 [IR8547] | 🔴 |
| SHA-1 (hardened, collision-detecting) | object hash | git repositories (default object format) | a classical problem, not a quantum one: Git uses hardened SHA-1 since 2.13 [GITHASH]; SHA-256 repos need Git 2.30+, are in public preview on GitHub since 2026-12-03 [GHSHA256], and become the default in Git 3.0 [GIT3]. An existing repo cannot be converted | 🟡 |
| MD5 | hash | legacy | broken | 🔴 |
| HMAC-SHA-256/384/512 | MAC | TLS, SSH | fine | 🟢 |

## Classical asymmetric: key exchange

Every algorithm here is broken by a large quantum computer (Shor's algorithm). That is the
"record now, decrypt later" risk. The December 2026 news adds a possible **classical** weakness in
256-bit curves [NSA26][VALSORDA].

**Watch item, not a verdict (2026-12-16):** a self-published preprint claims a deterministic
$L_q[1/2,\sqrt{12}]$ algorithm for the elliptic-curve discrete logarithm problem on any curve over a
finite field [ECDLP26]. That would be subexponential rather than polynomial, and the preprint reports no
implementation and no concrete cost for a named curve. It is not peer-reviewed, is primarily AI-generated,
and its authors state that no part of version 1 has been both checked and understood by a human. The
verdicts in the tables below do **not** take it into account; see
[../news/2026-12-16.ec-dlog-l-half-preprint.md](../news/2026-12-16.ec-dlog-l-half-preprint.md).

| Algorithm | Used in | Status | pqy |
|---|---|---|---|
| ECDH P-256 (secp256r1, prime256v1) | TLS, IKE | flagged by NSA [NSA26]; likely weaker per Valsorda [VALSORDA]; no public break [BITSIGHT] | 🟡 |
| X25519 (Curve25519) | TLS 1.3 default, SSH `curve25519-sha256` | flagged by NSA (not P-384/P-521) [NSA26] | 🟡 |
| ECDH P-384 (secp384r1) | TLS, CNSA 1.0 | kept by NSA list; quantum-vulnerable | 🟢 (interim) |
| ECDH P-521 (secp521r1) | TLS | kept by NSA list; quantum-vulnerable | 🟢 (interim) |
| X448 (Curve448) | TLS | not in NSA's kept list; rarely used | 🟡 |
| DH / FFDHE ≥ 3072 bit | TLS, SSH `diffie-hellman-group16/18` | quantum-vulnerable; OpenSSH 10.0 disables finite-field DH in sshd by default [SSH10] | 🟡 |
| DH 1024/2048 bit | legacy | Logjam; too small | 🔴 |
| RSA key transport | TLS ≤ 1.2 | no forward secrecy; removed in TLS 1.3 | 🔴 |

## Classical asymmetric: signatures (certificates, SSH keys)

| Algorithm | Used in | Status | pqy |
|---|---|---|---|
| ECDSA P-256 as **CA key** | TLS certificate chains | **Chrome distrusts it from 2027-03-15** [CHROME]; 27.5% of Nov 2026 certificates [CTLOGS] | 🔴 |
| ECDSA P-256 as leaf / SSH key | TLS server keys, `ecdsa-sha2-nistp256` | flagged by NSA [NSA26]; Google recommends moving off it [CHROME] | 🟡 |
| Ed25519 | SSH keys (default), signing | flagged by NSA (EdDSA) [NSA26]; no public attack | 🟡 |
| Ed448 | rare | EdDSA, flagged by NSA [NSA26] | 🟡 |
| ECDSA P-384 | Let's Encrypt YE1/YE2 + ISRG Root X2 [LE], CNSA 1.0 | kept by NSA list [NSA26]; quantum-vulnerable; deprecated after 2030 [IR8547] | 🟢 (interim) |
| ECDSA P-521 | rare | kept by NSA list | 🟢 (interim) |
| RSA-3072 / RSA-4096 | CA roots, SSH keys | RSA-3072 or P-384 is the NSA's base size for roots of trust; CNSA 1.0 minimum [NSA26]; deprecated after 2030 [IR8547] | 🟢 (interim) |
| RSA-2048 | most TLS leaves, Let's Encrypt YR1/YR2 [LE] | "2K may be required for legacy support" [NSA26]; per the FT (2026-12-03) the AI-lab findings do not compromise it | 🟡 |
| RSA < 2048 | legacy | too short | 🔴 |
| DSA | old SSH keys | removed in OpenSSH 10.0 [SSH10] | 🔴 |

## Post-quantum: key encapsulation (KEM)

| Algorithm | Standard | Used in | Status | pqy |
|---|---|---|---|---|
| ML-KEM-768 (Kyber) | FIPS 203 [FIPS203] | hybrid in TLS and SSH (below) | NIST standard | 🟢 |
| ML-KEM-1024 | FIPS 203 [FIPS203] | CNSA 2.0 level | required by CNSA 2.0 [NSA26] | 🟢 |
| ML-KEM-512 | FIPS 203 [FIPS203] | – | lowest level; not for CNSA | 🟢 |
| HQC | selected by NIST 2025-03 as a backup KEM [HQC] | – | draft standard pending; final expected 2027 [HQC] | 🟢 (future) |
| sntrup761 (NTRU Prime) | not NIST | SSH hybrid since OpenSSH 9.0 | fine as a hybrid | 🟢 |
| Classic McEliece, FrodoKEM | not NIST-standardized | niche | conservative alternatives | 🟢 (niche) |

### Hybrids actually deployed

| Name | Where | Status | pqy |
|---|---|---|---|
| **X25519MLKEM768** | TLS 1.3; default keyshare in OpenSSL 3.5+ [OSSL35]; Chrome, Firefox, Cloudflare, Google | recommended by Google [CHROME] | 🟢 |
| SecP256r1MLKEM768 / SecP384r1MLKEM1024 | TLS 1.3 | IETF hybrid groups | 🟢 |
| **mlkem768x25519-sha256** | SSH; default since OpenSSH 10.0 [SSH10][SSHPQ] | recommended | 🟢 |
| sntrup761x25519-sha512 | SSH; default in OpenSSH 9.0–9.9 [SSHPQ] | fine | 🟢 |

A hybrid stays secure as long as **either** part holds. That is why X25519 counts as 🟡 alone but
🟢 inside a hybrid.

## Post-quantum: signatures

| Algorithm | Standard | Used in | Status | pqy |
|---|---|---|---|---|
| ML-DSA-65 / ML-DSA-87 (Dilithium) | FIPS 204 [FIPS204] | future certificates, code signing | ML-DSA-87 required by CNSA 2.0 [NSA26]; reportedly holding up well [VALSORDA] | 🟢 |
| SLH-DSA (SPHINCS+) | FIPS 205 [FIPS205] | firmware, roots | hash-based; large signatures | 🟢 |
| FN-DSA (Falcon) | FIPS 206 (draft) | – | pending | 🟢 (future) |
| LMS / XMSS | NIST SP 800-208 [SP800208] | firmware and software signing (CNSA 2.0, LMS SHA-256/192 recommended [NSA26]) | stateful hash-based | 🟢 |
| Merkle Tree Certificates | IETF draft | web PKI | Google targets early 2027 with CAs [CHROME] | 🟢 (future) |

**Note:** OpenSSH has **no post-quantum signature / key types** yet [SSHPQ]. Neither do the
publicly trusted TLS certificates. Today the only post-quantum part of SSH and TLS is the key
exchange. For signatures, the practical hedge is a non-256-bit-curve fallback: RSA-3072+ or P-384.

## Deadlines

| Date | What |
|---|---|
| 2027-01-01 | CNSA 2.0 required for new national-security-system acquisitions (per press coverage of [NSA26]; the PDF itself does not state this date) |
| 2027-03-15 | Chrome stops trusting P-256 CA keys [CHROME] |
| 2027 H1 | Anthropic and OpenAI target migrating their own systems [AILABS] |
| 2030-01-02 | US federal agencies must support TLS 1.3 (OMB M-26-15, per [IR8547]) |
| 2030-12-31 | most sensitive US federal systems: post-quantum key establishment (EO 14412 / OMB M-26-15, per [IR8547]) |
| after 2030 | NIST deprecates quantum-vulnerable signatures and key establishment (ECDSA, EdDSA, RSA, DH/ECDH ≥ 112 bits); SHA-1 disallowed in FIPS modules [IR8547] |
| 2031-12-31 | most sensitive US federal systems: post-quantum signatures (EO 14412 / OMB M-26-15, per [IR8547]) |
| after 2035 | NIST disallows all of them [IR8547] |

## Sources

- **[NSA26]** NSA Cybersecurity Advisory, "Immediate Actions to Push Toward Post-Quantum" (PP-26-4956, December 2026 Ver 1.0), 2026-12-01, <https://media.defense.gov/2026/Dec/01/2004039413/-1/-1/0/CSA_Immediate_Actions_Push_Toward_PQC.PDF>. Its appendix has the CNSA 2.0 table (CNSS Policy 15, 2025-03) and the CNSA 1.0 table (2016-10).
- **[VALSORDA]** Filippo Valsorda, "What to Make of the NSA Advisory", 2026-12-02, <https://words.filippo.io/nsa-advisory/>
- **[CHROME]** Google Chrome Security Team, "Keeping HTTPS Connections Safe in Chrome", 2026-12-03, <https://blog.google/security/keeping-https-connections-safe-in-chrome/>
- **[CTLOGS]** ctlogs.dev, "Chrome will stop trusting P-256 CAs: 64 CAs signed 27.5% of November's certificates", 2026-12, <https://ctlogs.dev/blog/post-quantum-tls-certificates>
- **[BITSIGHT]** BitSight, "No Fire Yet (as of This Writing), but Plenty of Smoke Around NIST's P-256 Elliptic Curve", 2026-12-04, <https://www.bitsight.com/blog/is-nist-p-256-elliptic-curve-broken>
- **[AILABS]** PostQuantum.com, "Anthropic and OpenAI Disclose Cryptographic Weaknesses", 2026-12-06, <https://postquantum.com/post-quantum/anthropic-openai-cryptography-weaknesses/>
- **[ECDLP26]** Kaiyi Zhang (Tsinghua University), "Elliptic Curve Discrete Logarithms in L[1/2] Time", self-published preprint v1, 2026-12-16, <https://github.com/kzoacn/math/tree/main/preprints/Elliptic-Curve-Discrete-Logarithms-in-L-half-Time-December-16-2026>. Not peer-reviewed; primarily AI-generated; Theorem 1.2 has no end-to-end machine-checked proof.
- **[LE]** Let's Encrypt, "Chains of Trust", last updated 2026-11-11, <https://letsencrypt.org/certificates/>
- **[SSH10]** OpenSSH 10.0 release notes, 2025-04-09, <https://www.openssh.org/txt/release-10.0>
- **[SSH88]** OpenSSH 8.8 release notes, 2021-09-26, <https://www.openssh.org/txt/release-8.8>
- **[SSHPQ]** OpenSSH, "Post-Quantum Cryptography", checked 2026-12, <https://www.openssh.org/pq.html>
- **[OSSL35]** OpenSSL, "OpenSSL 3.5 Series Release Notes" (3.5.0: 2025-04-08), <https://openssl-library.org/news/openssl-3.5-notes/>
- **[FIPS203]** NIST, FIPS 203 Module-Lattice-Based Key-Encapsulation Mechanism Standard, 2024-08-13, <https://csrc.nist.gov/pubs/fips/203/final>
- **[FIPS204]** NIST, FIPS 204 Module-Lattice-Based Digital Signature Standard, 2024-08-13, <https://csrc.nist.gov/pubs/fips/204/final>
- **[FIPS205]** NIST, FIPS 205 Stateless Hash-Based Digital Signature Standard, 2024-08-13, <https://csrc.nist.gov/pubs/fips/205/final>
- **[HQC]** NIST, "NIST Selects HQC as Fifth Algorithm for Post-Quantum Encryption", 2025-03-11, <https://www.nist.gov/news-events/news/2025/03/nist-selects-hqc-fifth-algorithm-post-quantum-encryption>
- **[SP800208]** NIST SP 800-208, Recommendation for Stateful Hash-Based Signature Schemes, 2020-10, <https://csrc.nist.gov/pubs/sp/800/208/final>
- **[RIDDLE]** Koblitz & Menezes, "A Riddle Wrapped in an Enigma", IACR ePrint 2015/1018, 2015-10-21, <https://eprint.iacr.org/2015/1018>
- **[GITHASH]** Git project, "hash-function-transition" (last updated in Git 2.55.0, 2026-06-29), <https://git-scm.com/docs/hash-function-transition>
- **[GIT3]** Git project, "BreakingChanges" (last updated in Git 2.55.0, 2026-06-29), <https://git-scm.com/docs/BreakingChanges>
- **[GIT234]** GitHub Blog (Taylor Blau), "Highlights from Git 2.34" (SSH commit and tag signing), 2021-11-15, <https://blog.github.com/open-source/git/highlights-from-git-2-34/>
- **[GHSHA256]** GitHub Changelog, "SHA-256 Git repositories are now in public preview", 2026-12-03, <https://blog.github.com/changelog/2026-12-03-sha-256-git-repositories-are-now-in-public-preview/>
- **[IR8547]** NIST IR 8547 (final), "Transition to Post-Quantum Cryptography Standards", 2026-10-27 (draft 2024-11-12), <https://csrc.nist.gov/pubs/ir/8547/final>

_All URLs and dates were checked on 2026-12-06. The NSA advisory and NIST IR 8547 were read in full._
