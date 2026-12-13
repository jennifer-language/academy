# A program written for 0.29.0

Every call below was deprecated in 0.29.0 and is removed in 0.30.0, so this
program no longer runs. `jennifer fix upgrade.md` shows the rewrite of the
block for review. To apply it, copy the block into `old.j` and run
`jennifer fix -w old.j`.

```jennifer
# Written for 0.29.0, where every call below was deprecated.
use channel;
use compress;
use encoding;
use io;
import "csv.j" as csv;
import "http.j" as http;

def text as string init "a;b\n1;2\n";
def rows as list of list of string init csv.parseWith($text, ";");
io.printf("%v\n", $rows);

def ch as channel of int init channel.make(4);
channel.send($ch, 1);
io.printf("queued %d\n", channel.len($ch));

def data as bytes init encoding.encode("utf-8", $text);
io.printf("%d bytes\n", len(compress.pack("gzip", $data, "best")));

def o as http.Options;
$o.allowCrossOriginRedirect = true;
```
