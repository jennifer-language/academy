# pragma-jennifer-version: >=0.31.0

use io;
use fs;
use net;
use encoding;

# The client side: net.connectTLS offers X25519MLKEM768 first as well.
# Against `openssl s_server -groups X25519MLKEM768` (nothing else allowed)
# the handshake succeeds only because the client offers it.
def opts as net.TLSOptions init net.TLSOptions{caCert: fs.readBytes("cert.pem")};
def conn as net.Conn init net.connect("127.0.0.1:8444", net.ConnectOptions{tls: true, tlsOptions: $opts});
net.writeBytes($conn, encoding.encode("utf-8", "ping\n"));
def got as bytes init net.readBytes($conn, 100);
io.printf("handshake ok, read %d bytes\n", len($got));
net.close($conn);
