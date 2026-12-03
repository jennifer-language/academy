use io;
use fs;
use os;
use path;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

if (len(os.ARGS) != 2) {
    io.eprintf("usage: jennifer run convert.j FILE.md\n");
    exit 2;
}
def src as string init os.ARGS[1];
def name as string init path.stem($src);
def doc as doctree.Node init markdown.parse(fs.readString($src));

fs.writeString($name + ".html", doctree.render("html", $doc));

def opts as doctree.PdfOptions init doctree.pdfDefaults();
$opts.title = doctree.text(doctree.get($doc, "heading"));
$opts.bookmarkLevel = 2;
fs.writeBytes($name + ".pdf", doctree.renderPdf($doc, $opts));

io.printf("%s\n", doctree.render("ansi", $doc));
