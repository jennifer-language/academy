use io;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

def md as string init "# Shopping\n\n## Dairy\n\n- milk\n- eggs\n\n" +
    "Ask at [the shop](https://shop.example).\n";
def doc as doctree.Node init markdown.parse($md);

# Selectors: findAll, get
for (def h in doctree.findAll($doc, "heading")) {
    io.printf("h%d %s\n", doctree.level($h), doctree.text($h));
}
io.printf("%s\n", doctree.text(doctree.get($doc, "list/item[2]")));
def a as doctree.Node init doctree.get($doc, "paragraph/link");
io.printf("%s -> %s\n", doctree.text($a), doctree.attr($a, "href"));

# One level down per step; no match
io.printf("%v\n", doctree.has($doc, "paragraph/link"));
io.printf("%v\n", doctree.has($doc, "link"));
io.printf("[%s]\n", doctree.typeOf(doctree.get($doc, "table")));
