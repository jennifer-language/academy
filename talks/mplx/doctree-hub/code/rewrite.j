use io;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

# Rebuild a tree bottom-up. `step` sees each node after its children and
# returns what replaces it: [] drops it, [n] keeps it, more splices.
func rewrite(n as doctree.Node, step as func(doctree.Node) as list of doctree.Node) as list of doctree.Node {
    def kids as list of doctree.Node init [];
    for (def c in $n.children) {
        for (def k in rewrite($c, $step)) {
            $kids[] = $k;
        }
    }
    $n.children = $kids;
    return $step($n);
}

func dropRaw(n as doctree.Node) as list of doctree.Node {
    if ($n.kind == "html_inline" or $n.kind == "html_block") {
        return [];
    }
    return [$n];
}

func demote(n as doctree.Node) as list of doctree.Node {
    if ($n.kind == "heading") {
        $n.level = $n.level + 1;
    }
    return [$n];
}

func main() {
    def md as string init "# Notes\n\nRaw <u>html</u>.\n\n###### Fine print\n";
    def doc as doctree.Node init rewrite(markdown.parse($md), dropRaw)[0];
    io.printf("%s\n", doctree.render("html", $doc));
    $doc = rewrite($doc, demote)[0];
    try {
        doctree.toJson($doc); # the contract check, result unused
    } catch (e) {
        io.printf("%s: %s\n", $e.kind, $e.message);
    }
}

main();
