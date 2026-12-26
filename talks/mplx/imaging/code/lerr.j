# pragma-jennifer-version: >=0.31.0

use io;
import "label.j" as label;

def o as label.BarcodeOptions;
def l as label.Label init label.new(50.0, 30.0);
try {
    label.barcodeAt($l, "ean13", "40063813339^XZ", 2.0, 2.0, $o);
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
try {
    label.render($l, label.zpl(0));
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
try {
    label.quantity($l, -5);
} catch (e) {
    io.printf("%s: %s\n", $e.kind, $e.message);
}
