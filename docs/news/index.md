# News: December 2026 cryptography warnings

Summaries with short quotes, not full copies. Follow the link for each article. Each `source_id` matches a row in [`/sources.tsv`](../../sources.tsv), which pqy cites in its reports.

| Date | Publisher | Summary |
|---|---|---|
| 2026-10-27 | NIST | [NIST IR 8547: Transition to Post-Quantum Cryptography Standards (final)](2026-10-27.nist-ir-8547-final.md) |
| 2026-12-01 | NSA | [NSA Cybersecurity Advisory: Immediate Actions to Push Toward Post-Quantum (PP-26-4956)](2026-12-01.nsa-immediate-actions-pq.md) |
| 2026-12-02 | ONCD, NSA, CISA | [Joint Statement on Recent Advances in Cryptographic and Cybersecurity Capabilities](2026-12-02.oncd-nsa-cisa-joint-statement.md) |
| 2026-12-02 | Anthropic + 8 companies | [Joint statement on transition to post-quantum cryptography (Amazon, Anthropic, Apple, Cloudflare, Google, Meta, Microsoft, OpenAI, Oracle)](2026-12-02.pq-joint-statement.md) |
| 2026-12-02 | Filippo Valsorda | [Filippo Valsorda: What to Make of the NSA Advisory](2026-12-02.valsorda-nsa-advisory.md) |
| 2026-12-03 | Google Chrome Security Team | [Google: Keeping HTTPS Connections Safe in Chrome](2026-12-03.chrome-p256-ca-distrust.md) |
| 2026-12-03 | CSO Online | [CSO Online: NSA urges immediate post-quantum shift after AI labs report cryptography breakthroughs](2026-12-03.cso-nsa-ai-labs.md) |
| 2026-12-03 | Gizmodo | [Gizmodo: Cloudflare CEO Sparks Massive Crypto Sell-Off With Encryption Warning](2026-12-03.gizmodo-cloudflare-ceo-rsa.md) |
| 2026-12-04 | BitSight | [BitSight: No Fire Yet (as of This Writing), but Plenty of Smoke Around NIST's P-256 Elliptic Curve](2026-12-04.bitsight-p256-smoke.md) |
| 2026-12-04 | BleepingComputer | [BleepingComputer: Google Chrome to block ECDSA P-256 CA certs amid cryptography warnings](2026-12-04.bleepingcomputer-chrome-p256.md) |
| 2026-12-06 | PostQuantum.com | [PostQuantum.com: Anthropic and OpenAI Disclose Cryptographic Weaknesses](2026-12-06.ai-labs-joint-statement.md) |
| 2026-12-16 | Kaiyi Zhang (preprint, unverified) | [Preprint: Elliptic Curve Discrete Logarithms in L[1/2] Time](2026-12-16.ec-dlog-l-half-preprint.md) |
| 2026-12 | ctlogs.dev | [ctlogs.dev: Chrome will stop trusting P-256 CAs: 64 CAs signed 27.5% of November's certificates](2026-12.ctlogs-p256-cas.md) |

## Timeline
- 2015-08: the NSA drops P-256 from Suite B and keeps P-384 (background, see Koblitz & Menezes, "A Riddle Wrapped in an Enigma", IACR ePrint 2015/1018, 2015-10-21, <https://eprint.iacr.org/2015/1018>)
- 2026-10-27: NIST IR 8547 (final): classical public-key crypto deprecated after 2030, disallowed after 2035
- 2026-12-01: NSA advisory PP-26-4956 posted (press coverage on 2026-12-02)
- 2026-12-02: ONCD/NSA/CISA joint statement: AI companies disclosed discoveries affecting "some cryptography currently in use", "not an immediate and widespread threat"; joint statement of nine tech companies backing the US guidance to migrate to NIST PQC "as soon as possible" (no deadline); Valsorda's analysis
- 2026-12-02 (evening, ET): Cloudflare CEO Matthew Prince on X: "Assume anything that uses RSA or Elliptic Curve cryptography" (unconfirmed, no key size or curve named)
- 2026-12-03: Chrome announces it will distrust P-256 CA keys from 2027-03-15
- 2026-12-05: Anthropic/OpenAI joint statement
- 2026-12-16: a self-published, primarily AI-generated preprint (Kaiyi Zhang, Tsinghua) claims a deterministic $L_q[1/2,\sqrt{12}]$ algorithm for the elliptic-curve discrete logarithm problem — subexponential, not polynomial; unverified, no implementation, no curve broken. pqy's flags do not rest on it
- 2027-01-01: CNSA 2.0 required for new national-security-system acquisitions
- 2027-03-15: Chrome cutoff for P-256 CA keys
