use images;
use fs;
use io;

def data as bytes init fs.readBytes("bomb.png"); # 75 bytes
io.printf("%v\n", images.info($data));
try {
    images.decodeWith($data, # 4 Mpx, for uploads
        images.DecodeOptions{maxPixels: 4000000});
} catch (e) {
    if ($e.kind != "limit") { throw $e; }
    io.printf("%s\n", $e.message);
}
