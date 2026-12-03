use io;
use lists;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

func txt(s as string) as doctree.Node {
    return doctree.Node{kind: "text", text: $s};
}

# Put a list of the level-2 headings after the first block.
func withContents(doc as doctree.Node) as doctree.Node {
    def toc as doctree.Node init doctree.Node{kind: "list"};
    for (def h in doctree.findAll($doc, "heading")) {
        if ($h.level == 2) {
            def item as doctree.Node init doctree.Node{kind: "item"};
            $item.children[] = txt(doctree.text($h));
            $toc.children[] = $item;
        }
    }
    def rest as list of doctree.Node init $doc.children[1..];
    $doc.children = lists.concat([$doc.children[0], $toc], $rest);
    return $doc;
}

def md as string init "# Trip\n\n## Packing\n\nA list.\n\n## Route\n\nA map.\n";
io.printf("%s\n", doctree.render("ansi", withContents(markdown.parse($md))));
