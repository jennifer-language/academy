use io;
use crypto;
use encoding;
import "@deckyard/sealbox/" as sealbox;

def const SUITE as string init "hpke-mlkem768x25519";

# Envelope: one AES-256 data key seals the data once;
# HPKE wraps that key for each recipient's public key.
def team as map of string to crypto.Keypair init {
    "ada": crypto.keypair("mlkem768x25519"),
    "bob": crypto.keypair("mlkem768x25519"),
    "cy": crypto.keypair("mlkem768x25519")
};
def backup as bytes init encoding.encode("utf-8", "PLACEHOLDER backup, 1 MB in real life");

def dataKey as bytes init sealbox.newKey();
def box as bytes init sealbox.seal($backup, $dataKey);
def wrapped as map of string to bytes;
for (def name in ["ada", "bob", "cy"]) {
    $wrapped[$name] = crypto.wrap(SUITE, $dataKey, $team[$name].public);
}
io.printf(
    "data box %d bytes; key wrapped %d times, %d bytes each\n",
    len($box),
    len($wrapped),
    len($wrapped["bob"]));

# bob opens: unwrap his copy of the key, then the box
def key as bytes init crypto.unwrap(SUITE, $wrapped["bob"], $team["bob"].private);
io.printf("bob reads: %s\n", encoding.decode("utf-8", sealbox.open($box, $key)));
