use io;
use lists;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

# Every link in the tree, at any depth.
func links(n as doctree.Node) as list of doctree.Node {
    def found as list of doctree.Node init [];
    if ($n.kind == "link") {
        $found[] = $n;
    }
    for (def c in $n.children) {
        $found = lists.concat($found, links($c));
    }
    return $found;
}

def md as string init "Read [the manual](https://docs.jennifer-lang.dev/).\n\n" +
    "- try the [academy](https://academy.jennifer-lang.dev/)\n" +
    "- or **[the forge](https://git.jennifer-lang.dev/)**\n";
def doc as doctree.Node init markdown.parse($md);

for (def l in links($doc)) {
    io.printf("%s: %s\n", doctree.text($l), $l.url);
}
