# pragma-jennifer-version: >=0.31.0

use io;
use fs;
use httpd;

# HTTPS with nothing post-quantum in the code: Go's TLS stack offers
# the hybrid X25519MLKEM768 key exchange first.
def opts as httpd.Options init httpd.Options{
    certPem: fs.readBytes("cert.pem"),
    keyPem: fs.readBytes("key.pem")
};
def srv as httpd.Server init httpd.listen("127.0.0.1:8443", $opts);
io.printf("https://%s/\n", httpd.address($srv));
for (def i in 0..2) {
    def req as httpd.Request init httpd.accept($srv);
    httpd.respond($req, 200, "hello over TLS\n");
}
httpd.shutdown($srv);
