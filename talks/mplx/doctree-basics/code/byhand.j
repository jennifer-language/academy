use io;
import "doctree.j" as doctree;

func txt(s as string) as doctree.Node {
    return doctree.Node{kind: "text", text: $s};
}

def h1 as doctree.Node init doctree.Node{kind: "heading", level: 1};
$h1.children[] = txt("Hello");
def p as doctree.Node init doctree.Node{kind: "paragraph"};
$p.children[] = txt("Built by hand.");
def doc as doctree.Node init doctree.Node{kind: "document"};
$doc.children = [$h1, $p];
io.printf("%s\n", doctree.render("html", $doc));
