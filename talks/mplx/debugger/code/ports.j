use io;
use strings;
use convert;

func parsePorts(text as string) {
    def ports as list of int init [];
    for (def field in strings.split($text, ",")) {
        $ports[] = convert.toInt(strings.trim($field));
    }
    return $ports;
}

def config as string init "80, 443, 8080, 8443 ,9090,";
try {
    io.printf("%v\n", parsePorts($config));
} catch (e) {
    io.printf("bad port list\n");
}
