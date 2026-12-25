---
theme: obsidian
mode: dark
ratio: 16:9
transition: slide
---

# Post-quantum cryptography (PQC) with Jennifer

![Jennifer](jennifer-logo.png)

What a quantum computer breaks, what you use today and what replaces it:
ML-KEM (Kyber), hybrid HPKE, ML-DSA (Dilithium), quantum-safe TLS, and a
migration checklist.

December 2026, by [@mplx](https://github.com/mplx).\
Rebased on **Jennifer 0.31.0**, December 2026

<!-- notes:
This talk is for people who already use the crypto library and want to know
what changes when quantum computers enter the threat model. The classical
side, hashes, passwords, JWT and certificates, is the talk Crypto, tokens
and certificates with Jennifer; this one builds on it. It covers the
threat, the new primitives in 0.29.0 (ML-KEM-1024, hybrid HPKE, ML-DSA), what
TLS does for you without a code change, and what to migrate first. 0.29.0 is
the next release and not tagged yet: every output on these slides comes from
an interpreter built from the main branch and the programs in the code
folder. Everything post-quantum is in the default jennifer binary only.
-->

---

## Two quantum algorithms, two outcomes

| Algorithm | Speed-up | Hits | Result |
| --- | --- | --- | --- |
| Shor | exponential: factoring, discrete logs | RSA, DH, ECDH, X25519, ECDSA, Ed25519 | broken at any key size |
| Grover | square root: brute-force search | AES, ChaCha20, HMAC, SHA-2 preimages | n-bit key gives n/2 bits |

| Today | Against a quantum computer |
| --- | --- |
| AES-256, ChaCha20, SHA-256, HMAC-SHA256 | fine (128-bit search) |
| AES-128 | 64-bit search in theory |
| RSA, DH and elliptic-curve keys | replace |

<!-- notes:
Shor's algorithm solves factoring and discrete logarithms, on finite fields
and on elliptic curves alike, in polynomial time, so a bigger key only buys a
bigger quantum computer. Grover's algorithm speeds up unstructured search by a
square root: AES-256 keeps about 128 bits of security, which is plenty.
Grover also parallelises badly, so even the 64 bits of AES-128 are a
theoretical figure, not an attack. No cryptographically relevant quantum
computer, one that can run Shor against real key sizes, exists today. The day
one does is often called Q-Day; nobody can give you a reliable date, and this
talk does not try.
-->

---

## Harvest now, decrypt later

| | Key exchange, encryption | Signatures |
| --- | --- | --- |
| Attack | record today, decrypt once the machine exists | forge once the machine exists |
| Past data | exposed retroactively | old signatures stay valid |
| Urgency | now, for secrets that outlive the machine's arrival | before the machine; first for long-lived keys |
| Fix | ML-KEM, hybrid | ML-DSA |

Mosca: if secrecy needed (x) plus migration time (y) exceeds the time
until a quantum computer (z), you are already late.

<!-- notes:
Traffic captured today can be stored and decrypted later: the session key was
agreed with X25519 or ECDH, and Shor recovers it from the recorded public
values. That is why key exchange moves first, and why TLS already did. A
signature is different: forging one needs the quantum computer at the moment
of the attack, and a signature that was checked yesterday stays checked. The
exceptions are keys that live for decades, such as root certificates,
firmware signing keys and archived documents. Michele Mosca's inequality is
the planning tool: estimate x and y for your data; z is the unknown.
-->

---

## The standards behind the names

| Document | What | In Jennifer |
| --- | --- | --- |
| FIPS 203 (August 2024) | ML-KEM, formerly Kyber | `"mlkem768"`, `"mlkem1024"` |
| FIPS 204 (August 2024) | ML-DSA, formerly Dilithium | `"mldsa44"`, `"mldsa65"`, `"mldsa87"` |
| FIPS 205 (August 2024) | SLH-DSA, formerly SPHINCS+ | not offered |
| RFC 9180 + draft-ietf-hpke-pq | HPKE with the MLKEM768-X25519 KEM | `"hpke-mlkem768x25519"` |
| NIST IR 8547 (October 2026) | RSA and ECC deprecated after 2030, disallowed after 2035 | the timeline |
| CNSA 2.0 (NSA) | ML-KEM-1024, ML-DSA-87, AES-256, SHA-384 | `"mlkem1024"`, `"hpke-mlkem1024p384"`, `"mldsa87"` |

<!-- notes:
NIST published the first three post-quantum standards together in August
2024. ML-KEM and ML-DSA are lattice schemes; SLH-DSA is hash-based. HPKE is
the general public-key encryption framework of RFC 9180, and the IETF draft
on post-quantum HPKE adds the hybrid KEM Jennifer uses. NIST IR 8547 is the
transition plan: the draft of November 2024 became final in October 2026,
with high-risk systems expected to move well before 2035. CNSA 2.0 is the NSA suite for national
security systems and asks for the largest parameter sets, which is why
0.29.0 added ML-KEM-1024 next to ML-KEM-768.
-->

---

## Today and tomorrow, call by call

| You use today | Quantum-safe replacement |
| --- | --- |
| `crypto.wrap("nacl-sealedbox", ...)`, `"rsa-oaep-sha256"` | `crypto.wrap("hpke-mlkem768x25519", ...)` |
| `crypto.keypair("x25519")`, `"rsa3072"` | `crypto.keypair("mlkem768x25519")` |
| `crypto.agree("x25519", ...)` + HKDF | HPKE, or `encapsulate("mlkem768")` + HKDF + AEAD |
| `crypto.sign("ed25519" / "ecdsa-sha256" / "rsa-pss-sha256")` | `crypto.sign("mldsa65", ...)`, dual-signed at first |
| TLS with X25519 | X25519MLKEM768: upgrade the interpreter |
| AES-256, ChaCha20, SHA-256, HMAC, argon2id | unchanged |

<!-- notes:
This is the whole migration on one slide, and the rest of the talk shows each
row working. Everything that rests on factoring or on elliptic curves moves:
encryption to a public key, key agreement and signatures. The calls keep
their shape, so the change is mostly a new algorithm name and bigger keys.
Key agreement is the exception, because no post-quantum algorithm agrees on
a key the way X25519 does; it becomes a KEM, and HPKE hides that. The
symmetric row stays as it is, given 256-bit keys.
-->

---

## KEM, key agreement, encryption

| Primitive | Who does what | Jennifer |
| --- | --- | --- |
| Key agreement | both send a public key, both compute one secret | `crypto.agree("x25519", ...)` |
| KEM | sender draws a secret, locks it to the recipient's public key | `crypto.encapsulate` / `decapsulate` |
| Public-key encryption | sender seals data of any length to a public key | `crypto.wrap` / `unwrap` |
| Symmetric AEAD | both hold the key | `crypto.encrypt` / `decrypt` |

A KEM gives you a 32-byte secret, not a cipher. HPKE is KEM + KDF + AEAD.

<!-- notes:
Diffie-Hellman style key agreement is symmetric: either side can start, and
the static-static form needs no message at all. A KEM is one-way: only the
sender can produce a ciphertext, the recipient turns it back into the same
secret, and there is no post-quantum drop-in for X25519 agree. You still need
a key derivation and an authenticated cipher on top, which is exactly what
HPKE standardises. In practice you almost never call the KEM yourself:
TLS does it for you, and wrap does it for data you store or send. The
crypto talk introduced agree, wrap and AEAD encryption with classical keys.
-->

---

## ML-KEM, raw

```jennifer excerpt
def kp as crypto.Keypair init crypto.keypair($algo);
def enc as crypto.Encapsulation init crypto.encapsulate($algo, $kp.public);
def back as bytes init
    crypto.decapsulate($algo, $enc.ciphertext, $kp.private);
# a ciphertext for Alice, decapsulated with Mallory's key:
def wrong as bytes init
    crypto.decapsulate("mlkem768", $enc.ciphertext, $mallory.private);
```

```text
mlkem768: public 1184, ciphertext 1088, secret 32, same true
mlkem1024: public 1568, ciphertext 1568, secret 32, same true
wrong key: 32 bytes, same false
crypto | crypto.decapsulate: mlkem: invalid ciphertext length
```

<!-- notes:
The private key is the 64-byte FIPS 203 seed, so it is small to store; the
public key and ciphertext are over a kilobyte each. Decapsulating with the
wrong key does not fail: FIPS 203 prescribes implicit rejection, which returns
a pseudorandom secret that matches nothing. That denies an attacker an oracle,
but it also means the error shows up only later, when the AEAD fails to open.
Only a ciphertext of the wrong length is an error, of kind crypto. The loop
over both sets and the prints are left out.
-->

---

## Why hybrid

| Risk | Classical only | ML-KEM only | Hybrid |
| --- | --- | --- | --- |
| Quantum computer | broken | holds | holds |
| New attack on lattices | holds | broken | holds |
| Implementation bug in one half | exposed | exposed | the other half holds |
| Cost | 32-byte keys | about 1.1 KiB | about 1.2 KiB |

Hybrid: the key derives from both secrets; an attacker must break both.

<!-- notes:
ML-KEM is young compared with elliptic curves: the math has had far less
public scrutiny, and side-channel bugs in new code are likely. X25519 has
twenty years behind it but falls to Shor. Combining both means a break in
either one alone changes nothing. The extra 32 bytes are noise next to
ML-KEM's kilobyte, which is why TLS deployments, the HPKE draft and X-Wing
all pair ML-KEM-768 with X25519. Hybrid is also what makes the migration
safe to do today instead of waiting until ML-KEM has aged.
-->

---

## A hybrid, by hand

```jennifer excerpt
def eph as crypto.Keypair init crypto.keypair("x25519");
def ssX as bytes init crypto.agree("x25519", $eph.private, $toX);
def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $toK);
def ikm as bytes init binary.concat($enc.sharedSecret, $ssX);
def info as bytes init binary.join([encoding.encode("utf-8", LABEL),
    $eph.public, $enc.ciphertext, $toX]);
def key as bytes init crypto.deriveKey("hkdf-sha256", $ikm,
    binary.make(0), 32, crypto.KdfParams{info: $info});
```

```text
by hand: box 1184 for 24, overhead 1160, two public keys 32 + 1184
```

<!-- notes:
This is handrolled.j, condensed from its seal and combine functions. It
works: the recipient publishes two keys, the sender makes an ephemeral X25519
pair, encapsulates to the ML-KEM key, and derives one key from both secrets.
The combiner binds a label, the ephemeral public key, the KEM ciphertext and
the recipient's X25519 key, roughly what X-Wing does with SHA3-256. Every
line is a decision: the order of the secrets, what goes into info, then a
random nonce, XChaCha20-Poly1305 and a byte layout of your own. With Eve's keys the box fails to open, kind crypto.
None of it is wrong here, and none of it opens anywhere but in this program.
-->

---

## Where hand-rolling goes wrong

```jennifer excerpt
def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $toK);
def ct as bytes init
    crypto.blockEncrypt("aes-ctr", $msg, $enc.sharedSecret, $iv);
```

```text
naive, eve's key: no error, 24 bytes: 86e0ce50280ffb21...
```

| Mistake | Effect |
| --- | --- |
| Unauthenticated cipher after the KEM | wrong key or tampering gives garbage, silently |
| ML-KEM secret only, X25519 decorative | not hybrid at all |
| Combiner without the transcript | secrets can be mixed across sessions |
| Your own wire format | nothing else can open it |

<!-- notes:
The naive variant uses the KEM secret directly as an AES-CTR key. Because
decapsulation never fails, Eve's private key yields a 32-byte secret, CTR
decrypts with it, and the program gets 24 bytes of garbage with no error at
all. An AEAD would have caught it, but forgetting that is easy when the KEM
already looks like encryption. The other rows are the classic combiner
mistakes the HPKE draft and X-Wing were designed against. And even a correct
hand-rolled format is a format of one: no other library reads it.
-->

---

## HPKE: one call

```jennifer excerpt
def const SUITE as string init "hpke-mlkem768x25519";
def bob as crypto.Keypair init crypto.keypair("mlkem768x25519");
def box as bytes init crypto.wrap(SUITE, $msg, $bob.public);
def again as bytes init crypto.wrap(SUITE, $msg, $bob.public);
def plain as bytes init crypto.unwrap(SUITE, $box, $bob.private);
```

```text
bob: private 32, public 1216
box 1160 for 24, overhead 1136, same twice false
opened: db password: PLACEHOLDER
```

<!-- notes:
wrap seals any length of data to a public key, unwrap opens it with the
private key. One keypair carries both halves: the 1216-byte public key is
the ML-KEM-768 key followed by the X25519 key, and the private key is a
32-byte seed that expands to both. Every call draws fresh randomness, so the
same message never gives the same box. The box is the 1120-byte encapsulation
followed by the ciphertext and its 16-byte tag. Any HPKE implementation with
this suite and empty info and aad opens it, Go's crypto/hpke for one.
-->

---

## HPKE: the suite and its failures

| Parameter | Value |
| --- | --- |
| KEM | MLKEM768-X25519 (`0x647a`, X-Wing) |
| KDF, AEAD | HKDF-SHA256, ChaCha20-Poly1305 |
| Mode, `info`, `aad` | base, empty, empty |

```text
wrong key: crypto | crypto.unwrap: authentication failed (wrong key or
  tampered data)
flipped bit: crypto | crypto.unwrap: authentication failed (wrong key or
  tampered data)
truncated: crypto | crypto.unwrap: an hpke-mlkem768x25519 box is at least
  1136 bytes, got 1100
```

<!-- notes:
The suite is fixed, so there is nothing to configure and nothing to get
wrong: the KEM of the draft, HKDF-SHA256, and ChaCha20-Poly1305, which is
constant time without AES hardware and is the suite of the draft's test
vectors. Base mode means the box says nothing about who sent it; sign it if
the sender matters. A wrong key and a flipped bit give the same kind crypto
error with the same message. A box shorter than the overhead says so, which
reveals only its length. The lines are wrapped here.
-->

---

## Many recipients: wrap a key, not the data

```jennifer excerpt
def dataKey as bytes init sealbox.newKey();
def box as bytes init sealbox.seal($backup, $dataKey);
for (def name in ["ada", "bob", "cy"]) {
    $wrapped[$name] = crypto.wrap(SUITE, $dataKey, $team[$name].public);
}
def key as bytes init
    crypto.unwrap(SUITE, $wrapped["bob"], $team["bob"].private);
io.printf("bob reads: %s\n", encoding.decode("utf-8", sealbox.open($box, $key)));
```

```text
data box 65 bytes; key wrapped 3 times, 1168 bytes each
bob reads: PLACEHOLDER backup, 1 MB in real life
```

<!-- notes:
Envelope encryption: the data is sealed once with a random AES-256 key from
the sealbox deck, and only that 32-byte key is wrapped for each recipient.
Each wrapped key costs 1168 bytes, the 1136 bytes of HPKE overhead plus the
key, however large the data is. Adding a recipient later means wrapping the
key once more, not re-encrypting the backup. The same shape works for a
key-encryption key held by a service. The sealbox deck installs with jvc;
the code folder's deck.toml lists it.
-->

---

## ML-DSA: sign and verify

```jennifer excerpt
def kp as crypto.Keypair init crypto.keypair("mldsa65");
def a as bytes init crypto.sign("mldsa65", $msg, $kp.private);
def b as bytes init crypto.sign("mldsa65", $msg, $kp.private);
crypto.verify("mldsa65", $msg, $a[0..100], $kp.public);
crypto.verify("mldsa65", $msg, $a, $kp.public[0..100]);
crypto.publicKey("mldsa65", $kp.private) == $kp.public;
```

```text
same twice false, both verify true
short signature: false
short key: runtime | crypto.verify: an mldsa65 public key is 1952 raw
  bytes, got 100
public key from seed matches: true
```

<!-- notes:
The same sign and verify calls as Ed25519, with a new name. Signing is
hedged, FIPS 204's default: it mixes fresh randomness into each signature,
so two signatures of one message differ and both verify. It is pure ML-DSA
with an empty context, so any FIPS 204 verifier accepts the signature, but
one that expects HashML-DSA or a context string does not. As with Ed25519, a
bad signature is false and a malformed key is an error. The private key is
the 32-byte seed. The prints and the try block are left out.
-->

---

## The price: sizes

```text
algo     private public signature ok forged
ed25519       64     32        64 true false
mldsa44       32   1312      2420 true false
mldsa65       32   1952      3309 true false
mldsa87       32   2592      4627 true false
```

| Set | NIST category | Signature vs Ed25519 |
| --- | --- | --- |
| `"mldsa44"` | 2 | 38 x |
| `"mldsa65"` | 3, the default choice | 52 x |
| `"mldsa87"` | 5, CNSA 2.0 | 72 x |

<!-- notes:
The table is the real output of mldsa.j. Private keys are small because
Jennifer stores the seed, but public keys and signatures grow by a factor of
forty to seventy. That matters where signatures are many or bandwidth is
tight: a certificate chain carries several, a JWT goes into every request
header, a log entry signed per line multiplies. For a release artifact or a
firmware image, three kilobytes do not matter. Pick mldsa65 unless a policy
names another set: CNSA 2.0 asks for mldsa87.
-->

---

## When signatures need to move

| Signed thing | Lifetime | Move now? |
| --- | --- | --- |
| JWT, session token, TLS handshake | minutes | no: forging needs the machine at that moment |
| Release artifacts, firmware | years | yes, or dual-sign |
| Root and code-signing keys, archives | decades | yes |

Dual-sign during the transition: Ed25519 and ML-DSA over the same bytes,
verify both, accept only if both hold.

<!-- notes:
Signature migration is about how long a verifier keeps trusting a key, not
how long the data stays secret. A token that expires in fifteen minutes can
stay Ed25519 until the ecosystem moves. A firmware key burned into devices
for ten years cannot. Dual signing is the hybrid of the signature world:
it survives a break of either scheme, and old verifiers can keep checking
the Ed25519 half. Composite signature formats exist only as drafts, so in
Jennifer you store the two signatures side by side yourself.
-->

---

## TLS for free: the server

```jennifer excerpt
def opts as httpd.Options init httpd.Options{
    certPem: fs.readBytes("cert.pem"),
    keyPem: fs.readBytes("key.pem")
};
def srv as httpd.Server init httpd.listen("127.0.0.1:8443", $opts);
```

```text
$ curl -sv --cacert cert.pem https://127.0.0.1:8443/
* SSL connection using TLSv1.3 / TLS_AES_128_GCM_SHA256 / X25519MLKEM768 /
  id-ecPublicKey
$ curl -sv --curves X25519 --cacert cert.pem https://127.0.0.1:8443/
* SSL connection using TLSv1.3 / TLS_AES_128_GCM_SHA256 / x25519 /
  id-ecPublicKey
```

<!-- notes:
Nothing in this server mentions post-quantum. httpd leaves Go's key-exchange
preferences alone, so TLS 1.3 negotiates the hybrid X25519MLKEM768 with any
client that offers it, here curl on OpenSSL™ 4.1, and plain X25519 with one
that does not. Jennifer's own tests fail if a change ever pins the groups
without the hybrid. The certificate is still ECDSA: the handshake is
authenticated classically, which is fine, because forging it needs a
quantum computer during the connection. For a handshake that is
post-quantum end to end, crypto.privateKeyPem and crypto.csr make an ML-DSA
key and certificate request; httpd serves the certificate a CA signs, and
curl then reports id-ml-dsa-65. The curl lines are wrapped.
-->

---

## TLS for free: the client

```jennifer excerpt
def opts as net.TLSOptions init
    net.TLSOptions{caCert: fs.readBytes("cert.pem")};
def conn as net.Conn init net.connect("127.0.0.1:8444",
    net.ConnectOptions{tls: true, tlsOptions: $opts});
```

```text
$ openssl s_server -accept 127.0.0.1:8444 -groups X25519MLKEM768 ...
Supported groups: X25519MLKEM768:SecP256r1MLKEM768:SecP384r1MLKEM1024:
  x25519:secp256r1:secp384r1:secp521r1
Peer Temp Key: X25519MLKEM768
$ jennifer run tlsclient.j
handshake ok, read 5 bytes
```

<!-- notes:
The client side is the same: net.connect with tls, and so the http module, the
mail clients and everything else on top of net, offers the hybrid groups
first. The OpenSSL test server allows nothing but X25519MLKEM768, so the
handshake succeeds only because the client offers it; the server log
lists what the client sent. The same log shows the client also offers
ML-DSA signature algorithms. Upgrading the interpreter is the migration:
there is no setting to turn on.
-->

---

## The symmetric side

| What | Post-quantum status |
| --- | --- |
| `crypto.encrypt` with a 32-byte key | fine: AES-256 or ChaCha20 |
| `hash.compute("sha256")`, `hash.hmac` | fine |
| `@deckyard/sealbox` sealed box (AES-256-GCM) | fine |
| sealbox encrypt-then-MAC | fine with a 32-byte AES key |
| Fernet tokens (AES-128, fixed by the format) | 64-bit search in theory; prefer a sealed box |
| `hashPassword("argon2id")` | fine |

<!-- notes:
Symmetric crypto needs no new algorithms, only 256-bit keys, and Jennifer's
defaults already use them. The sealbox deck's sealed box is AES-256-GCM.
Fernet is fixed by its format to AES-128; a Grover attack on it is
theoretical, but there is no reason to choose it for new data. What does need
work is how symmetric keys travel: any key that was exchanged or wrapped with
RSA or X25519 is only as safe as that exchange. Rewrap such keys with HPKE.
-->

---

## What Jennifer leaves out

| Not offered | Why |
| --- | --- |
| SLH-DSA (FIPS 205) | not in Go's standard library |
| Falcon / FN-DSA | not in Go's standard library |
| ML-KEM-512 | not in Go's `crypto/mlkem`; below the recommended set |
| HashML-DSA, contexts, HPKE auth / PSK modes, `info` | one fixed, interoperable form each |
| Post-quantum JWT, COSE | JOSE / COSE specs were drafts when 0.29.0 was planned |
| Any of it on `jennifer-tiny` | the algorithm name is an error |

<!-- notes:
The rule is the same as for the rest of the crypto library: only what Go's
standard library or golang.org/x/crypto implements, so nothing is
hand-rolled, and only standardised forms. SLH-DSA would be the conservative,
hash-based signature, but it is not in Go yet. The jwt module has no
post-quantum algorithm because the JOSE registrations were still drafts
when this release was planned. If you need one of these, you are probably
implementing a protocol that fixes it; that is the time to ask for it on
the roadmap.
-->

---

## What comes next

| Status | What | Why it matters |
| --- | --- | --- |
| final, October 2026 | NIST IR 8547 | quantum-vulnerable public keys deprecated after 2030, disallowed after 2035 |
| draft | FIPS 206, FN-DSA (Falcon) | lattice signatures roughly a quarter the size of ML-DSA's |
| being standardised | HQC | a second KEM on other math, a backup for ML-KEM |
| IETF drafts | composite ML-DSA certificates, post-quantum JOSE / COSE | post-quantum PKI, JWT and CBOR tokens |
| in use | X25519MLKEM768 in TLS 1.3 | browsers, CDNs and Jennifer already negotiate it |

<!-- notes:
Post-quantum cryptography is moving fast and is heavily marketed, so it helps
to separate what is final from what is a draft. ML-KEM, ML-DSA and SLH-DSA
are final standards; NIST's transition plan is final; FN-DSA and HQC are on
their way, and the certificate and token formats are still IETF drafts.
Jennifer follows its usual rule: an algorithm arrives when Go's standard
library implements it, in a standardised form. Until then the names on the
previous slides are the quantum-safe choice.
-->

---

## Crypto-agility: one place to change

```jennifer excerpt
# TODAY: "x25519", "nacl-sealedbox", "ed25519"
def const NEXT as Suite init Suite{
    name: "next", boxKeys: "mlkem768x25519",
    box: "hpke-mlkem768x25519", sign: "mldsa65"
};
func sealFor(s as Suite, msg as bytes, pub as bytes) as bytes {
    return crypto.wrap($s.box, $msg, $pub);
}
```

```text
suite  box key  box   sign key  signature  ok
today       32    68        32         64  true
next      1216  1156      1952       3309  true
```

<!-- notes:
Crypto-agility means that changing an algorithm is a configuration change,
not a search through the code. In agile.j one struct names the algorithms,
TODAY with the sealed box and Ed25519, NEXT with HPKE and ML-DSA-65, and the
program only calls small wrappers such as sealFor and signWith. Switching
the whole program to post-quantum is one value. The output shows the price
of the switch: about a kilobyte per box and three per signature. Start with
a cryptographic inventory, a list of every place that calls these functions.
-->

---

## Migration checklist

- Upgrade the interpreter: TLS in `httpd` and `net` goes hybrid by itself
- Inventory every `wrap`, `agree`, RSA-OAEP and sealed-box use
- Encrypt to public keys with `"hpke-mlkem768x25519"`; rewrap stored keys
- Never use a raw KEM secret without HKDF and an AEAD
- Long-lived signing keys: `"mldsa65"` (or `"mldsa87"`), dual-sign first
- Leave short-lived tokens on Ed25519 for now
- Symmetric keys 256 bits; new data in sealed boxes, not Fernet
- Check the deployment uses the default binary, not `jennifer-tiny`

<!-- notes:
The order matters. Key exchange and encryption to public keys come first,
because recorded traffic and stored ciphertexts are exposed retroactively.
Most of TLS is done by upgrading. Data you encrypted to a public key with
the classical sealed box should be rewrapped, which only needs the private
key and a new public key. Signatures follow, starting with keys that live
longest. Keep crypto behind your own small functions, the crypto-agility of
the previous slide, so the next algorithm change, FN-DSA or HQC perhaps, is
one place in your code, not every call site.
-->

---

## Read more

- Library: [crypto](https://github.com/jennifer-language/jennifer/blob/main/docs/libraries/crypto.md),
  sections Key encapsulation, HPKE, Signatures
- TLS: `httpd.md` and `net.md` in `docs/libraries/`
- Milestones M30.41 to M30.44 in `docs/milestones.md`
- Deck: [deck-sealbox](https://github.com/deckyard/deck-sealbox), section Post-quantum
- Companion: [Crypto, tokens and certificates](https://academy.jennifer-lang.dev/talks/mplx/crypto/)
- Every program from these slides: the talk's `code/` folder

<!-- notes:
The crypto page lists every algorithm with its key and ciphertext sizes and
every error kind. The roadmap entries say what each change did and which
tests guard it, including the TLS tests that fail if the hybrid group is
ever dropped. The sealbox documentation has the table of its formats against
a quantum computer. The earlier crypto talk covers the classical side:
hashes, passwords, TOTP, JWT, OAuth2 and ACME.
-->
