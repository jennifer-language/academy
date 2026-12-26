# pragma-jennifer-version: >=0.31.0

import "ldap.j" as ldap;
import "transport.j" as transport;
use fs;
use io;
use net;
use os;

def const HOST as string init "localhost";
def const PLAIN as transport.Security init transport.Security.None;
def const LDAPS as transport.Security init transport.Security.Tls;
def dn as string init "cn=reader,dc=example,dc=org";
def pw as string init os.getEnv("LDAP_PW");
def s as ldap.Conn init ldap.connect(HOST + ":10389",
    transport.Security.Starttls);
def o as net.TLSOptions;
$o.caCert = fs.readBytes("lab-ca.pem");
def t as ldap.Conn init ldap.connect(HOST + ":10636", LDAPS, $o);
def p as ldap.Conn init ldap.connect(HOST + ":10389", PLAIN);
$p.allowInsecureAuth = true; # only to show what the server does
def codes as list of int;
for (def c in [$s, $t, $p]) {
    $codes[] = ldap.bind($c, $dn, $pw).code;
}
io.printf("StartTLS, LDAPS, plain: %a\n", $codes);
