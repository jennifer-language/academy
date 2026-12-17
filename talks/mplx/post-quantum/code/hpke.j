use io;
use crypto;
use encoding;

def const SUITE as string init "hpke-mlkem768x25519";

func tryOpen(name as string, boxArg as bytes, key as bytes) {
    try {
        crypto.unwrap(SUITE, $boxArg, $key);
        io.printf("%s: opened\n", $name);
    } catch (e) {
        io.printf("%s: %s | %s\n", $name, $e.kind, $e.message);
    }
}

def bob as crypto.Keypair init crypto.keypair("mlkem768x25519");
io.printf("bob: private %d, public %d\n", len($bob.private), len($bob.public));

# anyone with Bob's public key seals; only Bob opens
def msg as bytes init encoding.encode("utf-8", "db password: PLACEHOLDER");
def box as bytes init crypto.wrap(SUITE, $msg, $bob.public);
def again as bytes init crypto.wrap(SUITE, $msg, $bob.public);
io.printf(
    "box %d for %d, overhead %d, same twice %t\n",
    len($box),
    len($msg),
    len($box) - len($msg),
    $box == $again);
def plain as bytes init crypto.unwrap(SUITE, $box, $bob.private);
io.printf("opened: %s\n", encoding.decode("utf-8", $plain));

# one error for every way a box fails to open
def eve as crypto.Keypair init crypto.keypair("mlkem768x25519");
def flipped as bytes init $box;
$flipped[len($box) - 1] = $flipped[len($box) - 1] ^ 1;
tryOpen("wrong key", $box, $eve.private);
tryOpen("flipped bit", $flipped, $bob.private);
tryOpen("truncated", $box[0..1100], $bob.private);
