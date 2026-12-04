use io;
use crypto;

# ML-KEM: a fresh 32-byte secret, wrapped under the public key
for (def algo in ["mlkem768", "mlkem1024"]) {
    def kp as crypto.Keypair init crypto.keypair($algo);
    def enc as crypto.Encapsulation init crypto.encapsulate($algo, $kp.public);
    def back as bytes init crypto.decapsulate($algo, $enc.ciphertext, $kp.private);
    io.printf(
        "%s: public %d, ciphertext %d, secret %d, same %t\n",
        $algo,
        len($kp.public),
        len($enc.ciphertext),
        len($back),
        $back == $enc.sharedSecret);
}

# implicit rejection: the wrong private key gives a secret, not an error
def alice as crypto.Keypair init crypto.keypair("mlkem768");
def mallory as crypto.Keypair init crypto.keypair("mlkem768");
def enc as crypto.Encapsulation init crypto.encapsulate("mlkem768", $alice.public);
def wrong as bytes init crypto.decapsulate("mlkem768", $enc.ciphertext, $mallory.private);
io.printf("wrong key: %d bytes, same %t\n", len($wrong), $wrong == $enc.sharedSecret);

# a ciphertext of the wrong length is an error
try {
    crypto.decapsulate("mlkem768", $enc.ciphertext[0..100], $alice.private);
} catch (e) {
    io.printf("%s | %s\n", $e.kind, $e.message);
}
