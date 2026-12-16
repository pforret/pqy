# The L[1/2] ECDLP preprint: scope, and what the numbers actually say

Checked 2026-12-16. Companion to [../news/2026-12-16.ec-dlog-l-half-preprint.md](../news/2026-12-16.ec-dlog-l-half-preprint.md)
and [algorithms.md](algorithms.md).

A preprint of 2026-12-16 claims a deterministic $L_q[1/2,\sqrt{12}]$ algorithm for the elliptic-curve
discrete logarithm problem [ECDLP26]. It has drawn wide attention, including an offhand reaction from
Scott Aaronson in a blog comment [AARONSON]. Much of the circulating commentary lists everything that
elliptic curves touch and treats the list as an impact assessment.

This page does two things: it records what *would* be in scope if the result were both correct and
practical, and it plugs the paper's own constant into the paper's own formula. **pqy's flags do not change
on account of this preprint**, and the second section is why.

## 1. The arithmetic, which anyone can redo

$L_q[1/2,c] = \exp\!\big(c\sqrt{\ln q \cdot \ln\ln q}\,\big)$. With the paper's $c=\sqrt{12}\approx3.46$,
against the generic square-root attacks (Pollard rho, BSGS) that have been the state of the art for
elliptic curves since the 1990s:

| Curve | Claimed $L_q[1/2,\sqrt{12}]$ | Pollard rho $\approx\sqrt q$ | Which is faster |
|---|---:|---:|---|
| 160-bit (legacy) | $2^{114}$ | $2^{80}$ | rho, by $2^{34}$ |
| 224-bit | $2^{140}$ | $2^{112}$ | rho, by $2^{28}$ |
| **256-bit (P-256, secp256k1, Curve25519)** | $2^{152}$ | $2^{128}$ | **rho, by $2^{24}$** |
| 384-bit (P-384) | $2^{193}$ | $2^{192}$ | rho, barely |
| 521-bit (P-521) | $2^{231}$ | $2^{260}$ | the new bound, by $2^{29}$ |

The crossover is at about **392 bits**. For every curve in real deployment — secp256k1, P-256,
Curve25519, Ed25519, and P-384 — the claimed bound is *worse than an attack we have had for thirty years*.
It only starts winning on curves nobody uses for lack of a reason to, and even then by margins that leave
the result far above any feasible computation. Reproduce:

```python
from math import log, sqrt
L = lambda bits, c: c*sqrt(bits*log(2)*log(bits*log(2)))/log(2)   # log2 of L_q[1/2,c]
print(L(256, sqrt(12)), 256/2)                                     # 151.5  vs  128.0
```

Two caveats, pulling in opposite directions. $L$-notation hides a factor subexponential in its own right
(the paper writes $D_*=2^{O(\sqrt n)}$ and suppresses it), and the constant is only defined up to $o(1)$ in
the exponent, so these numbers are indicative, not a security proof — the true cost at 256 bits could be
higher or lower. But the gap is $2^{24}$, not $2^{2}$, and the paper itself says "all time estimates are
asymptotic" and offers no cost for any named curve.

### The sibling preprints point the same way

The same author posted two more results in the same week. Their bounds are the clearest evidence of what
this line of work is for:

| Preprint | Claimed bound | Existing state of the art | Verdict |
|---|---|---|---|
| Finite-field DLP via lattice Gaussian sums (2026-12-13) | $L_q[1/2,2\sqrt6]$ | NFS, $L_q[1/3,1.923]$ | $2^{717}$ vs $2^{117}$ at 2048 bits — **slower by $2^{600}$** |
| Binary-field DLP (2026-12-14) | deterministic $\widetilde O(n^{14})$ | quasi-polynomial since 2013 (BGJT/GKZ) | genuinely strong, but $\mathbb F_{2^n}$ is not used for RSA, DH, or any curve above |

An $L[1/3]$ algorithm for finite-field DLP has existed for decades, so an $L[1/2]$ one is not an
improvement in speed at all. What is new in this family is the *proof structure*: deterministic,
unconditional, no smoothness heuristics, no factorization supplied, and in places machine-checked. That is
a real contribution to complexity theory if it holds up. It is not an attack.

## 2. If it were correct *and* practical, what would be in scope

Recorded for completeness, and because crypto-agility planning should be done before it is needed, not
after. Nothing below is a current finding, and no item here changes a pqy flag today.

**In scope (any curve over any finite field, since the claim is general):** ECDSA, ECDH(E), EdDSA
(Ed25519/Ed448), X25519/X448, EC-Schnorr, BLS signatures, ECIES, EC commitment schemes and the
EC-based parts of many zero-knowledge systems. Curves: secp256k1, P-256/384/521, Curve25519/448,
Edwards25519/448, Brainpool, BN254, BLS12-381. Note that P-384 and P-521 are in scope too — a
subexponential attack is the one situation where **moving to a bigger curve of the same kind is not a
fix**, which is the single most important planning consequence on this page.

**Where that would land, by blast radius:**

- *Key recovery from a published public key* — the worst case, because no interception is needed and no
  device has to be touched: Bitcoin/Ethereum/XRP (secp256k1), Solana/Cardano/Monero (Ed25519 family),
  Ethereum validators (BLS12-381), hardware wallets, passkeys/FIDO2/WebAuthn, YubiKeys, HSMs and cloud KMS
  (the key leaves mathematically, not physically), smart cards and eID documents.
- *Forgery* — code signing, OS/firmware updates, Secure Boot, container and package signing, Git commit and
  tag signing, JWT (ES256/384/512, EdDSA), OAuth/OIDC, mTLS workload identity, DNSSEC, document signing.
- *Retrospective decryption of recorded traffic* — TLS 1.2/1.3, QUIC/HTTP3, SSH, WireGuard, IPsec/IKEv2,
  OpenVPN, PGP/GPG and S/MIME with EC keys, and the classical components of Signal, WhatsApp and iMessage.

**Not in scope of this result:** RSA, finite-field Diffie-Hellman (see the table above — the sibling
preprint's bound is far slower than existing NFS), AES, ChaCha20, SHA-2/SHA-3, HMAC, ML-KEM, ML-DSA,
SLH-DSA, and any hybrid key exchange that keeps an independently secure post-quantum component.

**The mitigation is the one already on the table.** Hybrid key exchange
(`sntrup761x25519-sha512`, `mlkem768x25519-sha256`, ML-KEM in TLS) stays secure if *either* half holds, so
it covers this scenario and the quantum one at once. That is exactly what `pqy audit` already checks and
exactly what the NSA advisory and NIST IR 8547 already tell you to deploy — this preprint adds urgency to
existing advice, and no new advice. For signatures, where no post-quantum option is deployable in SSH or
the web PKI yet, there is no clean hedge: a bigger curve does not help, so the fallback remains RSA-3072+
and planning for ML-DSA.

## 3. What would change pqy's verdict

Any one of: an independent end-to-end proof check (human or Lean) of Theorem 1.2; a record computation on a
real curve, even a small one; a concrete operation count for a named curve that beats $\sqrt q$; or a
confirmed link to the unnamed weaknesses Anthropic and OpenAI disclosed on 2026-12-05. Until then P-256 and
Curve25519 stay 🟡 — on the NSA inventory list, no public attack — and pqy says so.

## Sources

- **[ECDLP26]** Kaiyi Zhang (Tsinghua University), "Elliptic Curve Discrete Logarithms in L[1/2] Time", self-published preprint v1, 2026-12-16, <https://github.com/kzoacn/math/tree/main/preprints/Elliptic-Curve-Discrete-Logarithms-in-L-half-Time-December-16-2026>. Not peer-reviewed; primarily AI-generated; Theorem 1.2 has no end-to-end machine-checked proof. Sibling preprints of 2026-12-13 and 2026-12-14 are in the same repository.
- **[AARONSON]** Scott Aaronson, comment #33 on "Statement from Cryptographers", Shtetl-Optimized, 2026-12-15, <https://scottaaronson.blog/?p=10494>: "Wow. And so it begins. It is as I have foretold. Actually, more efficient than I foretold—I imagined something like N^1/3 rather than ~exp(√log(N))." A reaction in a comment thread, not a review; the post itself is about cryptographers asking the AI labs for model access.
- **[NSA26]**, **[IR8547]**, **[CHROME]**: see [algorithms.md](algorithms.md).
