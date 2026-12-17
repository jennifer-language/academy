use io;
use fs;
import "@deckyard/sheets/" as sheet;
import "@deckyard/docs/" as docs;
import "doctree.j" as doctree;

func node(kind as string) as doctree.Node {
    return doctree.Node{kind: $kind};
}

# A number is right-aligned; the text is what the format shows.
func cell(shown as string, v as sheet.Value) as doctree.Node {
    def n as doctree.Node init node("cell");
    $n.children[] = doctree.Node{kind: "text", text: $shown};
    if (sheet.kindOf($v) == "number") {
        $n.align = "right";
    }
    return $n;
}

# A reader: a sheet in, a doctree table out, the first row as its
# header. Formulas, styles and column widths stay behind.
func sheetTable(sArg as sheet.Sheet) as doctree.Node {
    def vals as list of list of sheet.Value init sheet.rows($sArg);
    def shown as list of list of string init sheet.displayRows($sArg);
    def table as doctree.Node init node("table");
    $table.attrs["headerRows"] = "1";
    for (def r in 0..len($shown)) {
        def row as doctree.Node init node("row");
        for (def c in 0..len($shown[$r])) {
            $row.children[] = cell($shown[$r][$c], $vals[$r][$c]);
        }
        $table.children[] = $row;
    }
    return $table;
}

def wb as sheet.Workbook init sheet.readCsv(fs.readString("prices.csv"), true);
def s as sheet.Sheet init sheet.sheetByName($wb, sheet.CSV_SHEET_NAME);
$s = sheet.setAreaStyle($s, "C2:C4", sheet.withFormat(sheet.style(), "0.00"));
def tree as doctree.Node init node("document");
$tree.children[] = sheetTable($s);
doctree.toJson($tree); # the contract check
io.printf("%s\n", doctree.render("ansi", $tree));
fs.writeBytes("prices.docx", docs.write(docs.fromDoctree($tree), "docx"));
io.printf("prices.docx: %d bytes\n", len(fs.readBytes("prices.docx")));
