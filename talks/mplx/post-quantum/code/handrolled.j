use io;
use crypto;
use binary;
use encoding;

# A hybrid box by hand: X25519 + ML-KEM-768 + HKDF + XChaCha20-Poly1305.
# It works, but every line is a decision that HPKE has already made.

def struct Recipient {
    x as crypto.Keypair,
    k as crypto.Keypair
};

def const LABEL as string init "talk-demo hybrid v1";

func combine(ssX as bytes, ssK as bytes, ephX as bytes, ct as bytes, toX as bytes) {
    # bind both secrets and the whole transcript, with a label
    def ikm as bytes init binary.concat($ssK, $ssX);
    def info as bytes init binary.join([encoding.encode("utf-8", LABEL), $ephX, $ct, $toX]);
    return crypto.deriveKey("hkdf-sha256", $ikm, binary.make(0), 32, crypto.KdfParams{info: $info});
}

func seal(msgArg as bytes, toX as bytes, toK as bytes) {
    def eph as crypto.Keypair init crypto.keypair("x25519");
    def ssX as bytes init crypto.agree("x25519", $eph.private, $toX);
    def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $toK);
    def key as bytes init combine($ssX, $enc.sharedSecret, $eph.public, $enc.ciphertext, $toX);
    def nonce as bytes init crypto.randBytes(24);
    def ct as bytes init crypto.encrypt(
        "xchacha20-poly1305",
        $msgArg,
        $key,
        $nonce,
        binary.make(0));
    return binary.join([$eph.public, $enc.ciphertext, $nonce, $ct]);
}

func open(boxArg as bytes, me as Recipient) {
    if (len($boxArg) < 32 + 1088 + 24 + 16) {
        throw Error{kind: "crypto", message: "box too short"};
    }
    def ephX as bytes init $boxArg[0..32];
    def ct as bytes init $boxArg[32..1120];
    def ssX as bytes init crypto.agree("x25519", $me.x.private, $ephX);
    def ssK as bytes init crypto.decapsulate("mlkem768", $ct, $me.k.private);
    def key as bytes init combine($ssX, $ssK, $ephX, $ct, $me.x.public);
    return crypto.decrypt(
        "xchacha20-poly1305",
        $boxArg[1144..len($boxArg)],
        $key,
        $boxArg[1120..1144],
        binary.make(0));
}

# The trap: ML-KEM never fails to decapsulate, so without an AEAD
# a wrong key decrypts to garbage instead of an error.
func naiveSeal(msgArg as bytes, toK as bytes) {
    def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $toK);
    def iv as bytes init crypto.randBytes(16);
    def ct as bytes init crypto.blockEncrypt("aes-ctr", $msgArg, $enc.sharedSecret, $iv);
    return binary.join([$enc.ciphertext, $iv, $ct]);
}

func naiveOpen(boxArg as bytes, priv as bytes) {
    def ss as bytes init crypto.decapsulate("mlkem768", $boxArg[0..1088], $priv);
    return crypto.blockDecrypt("aes-ctr", $boxArg[1104..len($boxArg)], $ss, $boxArg[1088..1104]);
}

def bob as Recipient init Recipient{x: crypto.keypair("x25519"), k: crypto.keypair("mlkem768")};
def eve as Recipient init Recipient{x: crypto.keypair("x25519"), k: crypto.keypair("mlkem768")};
def msg as bytes init encoding.encode("utf-8", "db password: PLACEHOLDER");

def box as bytes init seal($msg, $bob.x.public, $bob.k.public);
io.printf(
    "by hand: box %d for %d, overhead %d, two public keys %d + %d\n",
    len($box),
    len($msg),
    len($box) - len($msg),
    len($bob.x.public),
    len($bob.k.public));
io.printf("opened: %s\n", encoding.decode("utf-8", open($box, $bob)));
try {
    open($box, $eve);
} catch (e) {
    io.printf("eve: %s | %s\n", $e.kind, $e.message);
}

def weak as bytes init naiveSeal($msg, $bob.k.public);
def garbage as bytes init naiveOpen($weak, $eve.k.private);
io.printf(
    "naive, eve's key: no error, %d bytes: %s...\n",
    len($garbage),
    encoding.toText("hex", $garbage[0..8]));
