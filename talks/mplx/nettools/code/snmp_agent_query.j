# pragma-jennifer-version: >=0.31.0

import "snmp.j" as snmp;
use io;

def c as snmp.Client init snmp.client("127.0.0.1", "lab-ro-7f3a",
    snmp.Options{port: 16170, timeoutMs: 1000, attempts: 2});
for (def vb in snmp.walk($c, "1.3.6.1.4.1.32473.1")) {
    io.printf("%s [%s] %s\n", $vb.oid, $vb.type, $vb.value);
}
