use io;
use json;
import "markdown.j" as markdown;
import "rst.j" as rst;
import "myst.j" as myst;
import "doctree.j" as doctree;

# One reader per source format: text in, tree out.
func read(fmt as string, src as string) as doctree.Node {
    match ($fmt) {
        when "md" { return markdown.parse($src); }
        when "rst" { return rst.parse($src); }
        when "myst" { return myst.parse($src); }
        when "json" { return doctree.fromJson(json.decode($src)); }
    }
    throw Error{kind: "value", message: "no reader: " + $fmt};
}

# One writer per target format: tree in, text out.
func write(fmt as string, tree as doctree.Node) as string {
    match ($fmt) {
        when "html", "xhtml", "ansi" { return doctree.render($fmt, $tree); }
        when "json" { return json.encode(doctree.toJson($tree)); }
        when "pdf" {
            def pdf as bytes init doctree.renderPdf($tree, doctree.pdfDefaults());
            return "{len($pdf)} bytes of PDF";
        }
    }
    throw Error{kind: "value", message: "no writer: " + $fmt};
}

func convert(src as string, source as string, target as string) as string {
    return write($target, read($source, $src));
}

def sources as map of string to string init {
    "md": "Setup\n=====\n\nRun *make*.\n\n> [!NOTE]\n> Needs Go.\n",
    "rst": "Setup\n=====\n\nRun *make*.\n\n.. note:: Needs Go.\n",
    "myst": "# Setup\n\nRun *make*.\n\n" + '```{note}' + "\nNeeds Go.\n```\n"
};
def md as doctree.Node init read("md", $sources["md"]);
def rs as doctree.Node init read("rst", $sources["rst"]);
io.printf("md == myst: %v, md == rst: %v\n", $md == read("myst", $sources["myst"]), $md == $rs);
io.printf("rst heading attrs: %v\n", doctree.get($rs, "heading").attrs);
io.printf("md -> pdf: %s\n", convert($sources["md"], "md", "pdf"));
def text as string init convert($sources["rst"], "rst", "json");
io.printf("rst -> json: %d bytes -> ansi:\n%s\n", len($text), convert($text, "json", "ansi"));
