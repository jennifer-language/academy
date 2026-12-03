use io;
use fs;
import "markdown.j" as markdown;
import "doctree.j" as doctree;

def md as string init "# Hello\n\nSome *styled* `code` text.\n";
def doc as doctree.Node init markdown.parse($md);
io.printf("%s\n", doctree.render("html", $doc));
io.printf("%s\n", doctree.render("ansi", $doc));
def opts as doctree.PdfOptions init doctree.pdfDefaults();
fs.writeBytes("hello.pdf", doctree.renderPdf($doc, $opts));
