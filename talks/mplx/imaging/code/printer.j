# pragma-jennifer-version: >=0.31.0

use io;
use net;
use encoding;

# a stand-in for a printer's raw port: print one job and stop
def l as net.Listener init net.listen("127.0.0.1:9100");
def c as net.Conn init net.accept($l);
net.setIdleTimeout($c, 5000);
def job as bytes init net.readAll($c, net.ReadOptions{maxBytes: 1000000});
net.close($c);
net.close($l);
io.printf("%d bytes:\n%s", len($job), encoding.decode("utf-8", $job));
