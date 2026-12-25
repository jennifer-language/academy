# Post-quantum cryptography (PQC) with Jennifer: the code

The programs behind the slides, for Jennifer 0.31.0. Everything post-quantum
is in the default `jennifer` binary only; `jennifer-tiny` refuses the
algorithm names. Run each from this folder with `jennifer run <file>.j`. Keys
are generated fresh on every run; the secrets are placeholders.

- `kem.j`: ML-KEM-768 and ML-KEM-1024 sizes, implicit rejection with the
  wrong key, a ciphertext of the wrong length ("ML-KEM, raw").
  Run: `jennifer run kem.j`
- `handrolled.j`: a hybrid X25519 + ML-KEM-768 box built from HKDF and
  XChaCha20-Poly1305, and a naive variant whose wrong key decrypts to garbage
  without an error ("A hybrid, by hand", "Where hand-rolling goes wrong").
  Run: `jennifer run handrolled.j`
- `hpke.j`: `crypto.wrap` / `unwrap` with `"hpke-mlkem768x25519"`, sizes, and
  a wrong key, a flipped bit and a truncated box ("HPKE: one call", "HPKE:
  the suite and its failures"). Run: `jennifer run hpke.j`
- `recipients.j`: envelope encryption, one AES-256 data key from
  `@deckyard/sealbox` wrapped with HPKE for three recipients ("Many
  recipients: wrap a key, not the data"). The deck is listed in `deck.toml`.
  Run: `jvc install`, then `jennifer run recipients.j`
- `mldsa.j`: Ed25519 and ML-DSA-44 / 65 / 87 key and signature sizes, hedged
  signing, a short signature and a short key ("ML-DSA: sign and verify",
  "The price: sizes"). Run: `jennifer run mldsa.j`
- `agile.j`: crypto-agility, one `Suite` value naming the algorithms behind
  small wrappers, run once with the classical suite (sealed box, Ed25519) and
  once with the post-quantum one (HPKE, ML-DSA-65), with the sizes of each
  ("Crypto-agility: one place to change"). Run: `jennifer run agile.j`
- `make-cert.sh`: writes a throwaway self-signed certificate for 127.0.0.1,
  `cert.pem` and `key.pem`, with OpenSSL. Run it once before the TLS demos:
  `./make-cert.sh`
- `tls.j`: an HTTPS server on `127.0.0.1:8443` that answers two requests and
  exits ("TLS for free: the server"). Run: `jennifer run tls.j &`, then
  `curl -sv --cacert cert.pem https://127.0.0.1:8443/` and
  `curl -sv --curves X25519 --cacert cert.pem https://127.0.0.1:8443/`; the
  `SSL connection using` line names the key exchange. Needs a curl and an
  OpenSSL that know `X25519MLKEM768` (the slides used OpenSSL 4.1).
- `tlsclient.j`: `net.connect` with `tls: true` to a TLS server that allows only
  `X25519MLKEM768` ("TLS for free: the client"). Start the server in a second
  terminal with
  `openssl s_server -accept 127.0.0.1:8444 -cert cert.pem -key key.pem -groups X25519MLKEM768 -tls1_3 -naccept 1 -rev`,
  then `jennifer run tlsclient.j`; the server prints `Peer Temp Key:
  X25519MLKEM768`.
