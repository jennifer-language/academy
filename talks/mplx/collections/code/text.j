use io;
use encoding;

def word as string init "Grüße";
io.printf("%d characters, %d bytes\n", len($word), encoding.lenBytes($word));
io.printf("first three: %s\n", $word[0..3]);
def raw as bytes init encoding.encode("utf-8", $word);
io.printf("%d bytes, the first is %d\n", len($raw), $raw[0]);
