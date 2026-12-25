# pragma-jennifer-version: >=0.31.0

use io;
import "mqtt.j" as mqtt;
import "transport.j" as transport;
def c as mqtt.Client init mqtt.connect(mqtt.Options{host: "127.0.0.1", port: 11883,
    clientId: "bug", keepaliveSec: 30, security: transport.Security.None,
    username: "demo", password: "changeme"});
$c = mqtt.subscribeQos1($c, "commands/#");
mqtt.publish($c, "commands/reboot", "now", mqtt.PublishOptions{qos: 1});
io.printf("published\n");
def got as list of mqtt.Message init mqtt.poll($c, 2000);
io.printf("poll got %d message(s)\n", len($got));
mqtt.disconnect($c);
