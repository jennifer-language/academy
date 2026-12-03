use io;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

# Every heading one level smaller, in a copy.
func demote(n as doctree.Node) as doctree.Node {
    if ($n.kind == "heading" and $n.level < 6) {
        $n.level = $n.level + 1;
    }
    for (def i in 0..len($n.children)) {
        $n.children[$i] = demote($n.children[$i]);
    }
    return $n;
}

def doc as doctree.Node init markdown.parse("# Notes\n\n## Monday\n\nText.\n");
def sub as doctree.Node init demote($doc);
io.printf("%s\n", doctree.render("html", $doc));
io.printf("%s\n", doctree.render("html", $sub));
