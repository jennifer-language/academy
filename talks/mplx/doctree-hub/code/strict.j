use io;
use json;
use strings;
import "doctree.j" as doctree;

# A service that accepts trees from elsewhere: two kinds, two answers.
func load(s as string) as string {
    try {
        def t as doctree.Node init doctree.fromJson(json.decode($s));
        return "ok, " + doctree.text($t);
    } catch (e) {
        if ($e.kind == "limit") {
            return "413 " + $e.message;
        }
        if ($e.kind == "doctree" or $e.kind == "json") {
            return "422 " + $e.message;
        }
        throw $e;
    }
}

def leaf as string init '{"kind":"paragraph","children":[{"kind":"text","text":"hi"}]}';
def deep as string init strings.replicate('{"kind":"quote","children":[', 205) + $leaf +
    strings.replicate(']}', 205);
for (def root in [$leaf, $deep, '{"kind":"document","color":"red"}']) {
    io.printf("%s\n", load('{"doctree":1,"root":' + $root + '}'));
}
io.printf("%s\n", load('{"doctree":2,"root":' + $leaf + '}'));
io.printf("%s\n", load('{"doctree":1,"root":{"kind":"document"'));
