use io;
use crypto;
use encoding;

def msg as bytes init encoding.encode("utf-8", "release 1.4.2 sha256:PLACEHOLDER");
def forged as bytes init encoding.encode("utf-8", "release 1.4.3 sha256:PLACEHOLDER");

io.printf("algo     private public signature ok forged\n");
for (def algo in ["ed25519", "mldsa44", "mldsa65", "mldsa87"]) {
    def kp as crypto.Keypair init crypto.keypair($algo);
    def sig as bytes init crypto.sign($algo, $msg, $kp.private);
    def ok as bool init crypto.verify($algo, $msg, $sig, $kp.public);
    def bad as bool init crypto.verify($algo, $forged, $sig, $kp.public);
    io.printf(
        "%s|pad=8|align=left %d|pad=7 %d|pad=6 %d|pad=9 %t %t\n",
        $algo,
        len($kp.private),
        len($kp.public),
        len($sig),
        $ok,
        $bad);
}

# hedged: two signatures of one message differ, both verify
def kp as crypto.Keypair init crypto.keypair("mldsa65");
def a as bytes init crypto.sign("mldsa65", $msg, $kp.private);
def b as bytes init crypto.sign("mldsa65", $msg, $kp.private);
def both as bool init crypto.verify("mldsa65", $msg, $a, $kp.public) and
    crypto.verify("mldsa65", $msg, $b, $kp.public);
io.printf("same twice %t, both verify %t\n", $a == $b, $both);

# a short signature is false; a short key is an error
def short as bool init crypto.verify("mldsa65", $msg, $a[0..100], $kp.public);
io.printf("short signature: %t\n", $short);
try {
    crypto.verify("mldsa65", $msg, $a, $kp.public[0..100]);
} catch (e) {
    io.printf("short key: %s | %s\n", $e.kind, $e.message);
}

# the private key is the 32-byte seed; the public key follows from it
def pub as bytes init crypto.publicKey("mldsa65", $kp.private);
io.printf("public key from seed matches: %t\n", $pub == $kp.public);
