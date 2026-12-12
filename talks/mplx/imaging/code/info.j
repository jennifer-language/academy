# pragma-jennifer-version: >=0.29.0

use images;
use fs;
use io;

def data as bytes init fs.readBytes("holiday.jpg");
io.printf("%v\n", images.info($data)); # the header only

def photo as images.Image init images.decode($data);
def thumb as images.Image init images.fit($photo, 320, 320);
io.printf("%v\n", $thumb);
def jpeg as images.EncodeOptions init images.EncodeOptions{quality: 85};
fs.writeBytes("thumb.jpg", images.encodeWith("jpeg", $thumb, $jpeg));
fs.writeBytes("thumb.png", images.encode("png", $thumb));
