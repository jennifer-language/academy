# A program written for 0.30.0

It runs on 0.31.0 with the same output, and lint reports six deprecations.

```jennifer
use io;
use json;
import "csv.j" as csv;
import "plot.j" as plot;
import "webhook.j" as webhook;

def text as string init "tea;4\nrice;2\n";

func total(text as string) as int {
    def sum as int init 0;
    for (def row in csv.parseDialect($text, csv.dialect(";"))) {
        $sum = $sum + len($row[0]);
    }
    return $sum;
}

io.printf("%d\n", total($text));
def o as json.DecodeOptions init json.DecodeOptions{maxDepth: 8, maxNodes: 100};
io.printf("%v\n", json.decodeWith("[1, 2]", $o));
def po as plot.Options init plot.defaults();
def line as plot.Series init plot.series("tea", [1.0, 2.0], [4.0, 2.0]);
plot.save(plot.chart([$line], $po), "tea.svg");
def ok as bool init webhook.stripeVerify("secret", "body", "t=1,v1=0", 300, 1);
io.printf("%t\n", $ok);
```
