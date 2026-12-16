use io;
use strings;
import "markdown.j" as markdown;

for (def n in [30, 40]) {
    def md as string init strings.replicate("*a ", $n) + "x" + strings.replicate(" a*", $n);
    try {
        def html as string init markdown.toHtml($md);
        io.printf("%d levels: %d <em>\n", $n, strings.count($html, "<em>"));
    } catch (e) {
        if ($e.kind != "limit") {
            throw $e;
        }
        io.printf("%d levels: %s\n", $n, $e.message);
    }
}
