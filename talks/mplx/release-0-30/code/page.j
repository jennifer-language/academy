# 0.30.0: Markdown with maths and front matter, a transform, a standalone
# HTML page, and the links a PDF could not resolve.
use io;
import "doctree.j" as doctree;
import "markdown.j" as markdown;

def md as string init '---
title: Orbits
lang: en
---

# Kepler

The *third* law: $T^2 \propto a^3$. Data in [the table](#data).
';

def opts as markdown.ParseOptions;
$opts.math = true;
$opts.frontMatter = true;
def doc as doctree.Node init markdown.parseWith($md, $opts);

# A transform sees each node after its children: emphasis becomes strong.
func strongerEmphasis(n as doctree.Node) as doctree.Node {
    if ($n.kind == "emphasis") {
        $n.kind = "strong";
    }
    return $n;
}
$doc = doctree.transform($doc, strongerEmphasis);

# A complete page, its head from the metadata.
def ho as doctree.HtmlOptions;
$ho.standalone = true;
io.printf("%s", doctree.renderHtml($doc, $ho));

# The PDF layout reports a #link that lands nowhere.
def r as doctree.PdfResult init doctree.layoutPdf($doc, doctree.pdfDefaults());
for (def u in $r.unresolved) {
    io.printf("pdf: line %d: %s #%s\n", $u.line, $u.what, $u.id);
}
