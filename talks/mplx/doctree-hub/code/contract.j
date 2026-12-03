use io;
import "doctree.j" as doctree;

func txt(s as string) as doctree.Node {
    return doctree.Node{kind: "text", text: $s};
}

func para(s as string) as doctree.Node {
    return doctree.Node{kind: "paragraph", children: [txt($s)]};
}

func doc(kids as list of doctree.Node) as doctree.Node {
    return doctree.Node{kind: "document", children: $kids};
}

# Five trees that break the contract, each in one way.
def bad as list of doctree.Node init [
    doc([doctree.Node{kind: "list", children: [para("x")]}]),
    doc([txt("loose")]),
    doc([doctree.Node{kind: "heading", level: 7, children: [txt("h")]}]),
    doc([doctree.Node{kind: "list", attrs: {"start": "x"}}]),
    doc([doctree.Node{kind: "callout", children: [para("y")]}])
];
for (def t in $bad) {
    try {
        doctree.toJson($t);
    } catch (e) {
        io.printf("%s\n", $e.message); # every one is kind "doctree"
    }
}
io.printf("--- the HTML renderer on the same trees\n");
for (def t in $bad) {
    try {
        io.printf("[%s]\n", doctree.render("html", $t));
    } catch (e) {
        io.printf("%s: %s\n", $e.kind, $e.message);
    }
}
