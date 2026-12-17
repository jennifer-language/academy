use io;
use crypto;
use encoding;

# Crypto-agility: one value names the algorithms, the program calls these
# wrappers. Moving to post-quantum changes the value, not the call sites.
def struct Suite {
    name as string,
    boxKeys as string,
    box as string,
    sign as string
};

def const TODAY as Suite init Suite{
    name: "today",
    boxKeys: "x25519",
    box: "nacl-sealedbox",
    sign: "ed25519"
};
def const NEXT as Suite init Suite{
    name: "next",
    boxKeys: "mlkem768x25519",
    box: "hpke-mlkem768x25519",
    sign: "mldsa65"
};

func sealFor(s as Suite, msgArg as bytes, pub as bytes) as bytes {
    return crypto.wrap($s.box, $msgArg, $pub);
}

func openWith(s as Suite, box as bytes, priv as bytes) as bytes {
    return crypto.unwrap($s.box, $box, $priv);
}

func signWith(s as Suite, msgArg as bytes, priv as bytes) as bytes {
    return crypto.sign($s.sign, $msgArg, $priv);
}

func checkWith(s as Suite, msgArg as bytes, sig as bytes, pub as bytes) as bool {
    return crypto.verify($s.sign, $msgArg, $sig, $pub);
}

def msg as bytes init encoding.encode("utf-8", "api key: PLACEHOLDER");
io.printf("suite  box key  box   sign key  signature  ok\n");
for (def s in [TODAY, NEXT]) {
    def bob as crypto.Keypair init crypto.keypair($s.boxKeys);
    def me as crypto.Keypair init crypto.keypair($s.sign);
    def box as bytes init sealFor($s, $msg, $bob.public);
    def sig as bytes init signWith($s, $msg, $me.private);
    io.printf(
        "%s|pad=5  %d|pad=7  %d|pad=4  %d|pad=8  %d|pad=9  %t\n",
        $s.name,
        len($bob.public),
        len($box),
        len($me.public),
        len($sig),
        openWith($s, $box, $bob.private) == $msg and checkWith($s, $msg, $sig, $me.public));
}
