# pragma-jennifer-version: >=0.29.0

use io;
use fs;
import "csv.j" as csv;

def r as csv.Reader init
    csv.readerDialect(fs.open("bad.csv", "read"), csv.dialect(";"));
while (not csv.readerEof($r)) {
    try { io.printf("ok:   %s\n", csv.readRow($r)[0]); }
    catch (e) { io.printf("skip: %s (%s)\n", $e.message, $e.kind); }
}
csv.closeReader($r);
