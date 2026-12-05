use io;
use json;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

def doc as doctree.Node init markdown.parse("# Title\n\n- one\n- two\n");

# 1. A copy is not the tree: changing $h leaves $doc alone.
def h as doctree.Node init doctree.get($doc, "heading");
$h.level = 2;
io.printf("still h%d\n", doctree.level(doctree.get($doc, "heading")));

# 2. Selector indexes start at 1.
try {
    doctree.get($doc, "list/item[0]");
} catch (e) {
    io.printf("[%s] %s\n", $e.kind, $e.message);
}

# 3. A heading has levels 1 to 6.
try {
    doctree.render("html", doctree.Node{kind: "heading", level: 7});
} catch (e) {
    io.printf("[%s] %s\n", $e.kind, $e.message);
}

# 4. fromJson checks the shape: a list holds items only.
try {
    doctree.fromJson(json.decode('{"doctree":1,"root":{"kind":"list","children":[{"kind":"paragraph"}]}}'));
} catch (e) {
    io.printf("[%s] %s\n", $e.kind, $e.message);
}

# 5. Trees have size caps: 200 levels deep, 500,000 nodes.
def deep as doctree.Node init doctree.Node{kind: "paragraph"};
for (def i in 0..250) {
    $deep = doctree.Node{kind: "quote", children: [$deep]};
}
try {
    doctree.render("html", $deep);
} catch (e) {
    io.printf("[%s] %s\n", $e.kind, $e.message);
}
