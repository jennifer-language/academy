use io;

# A connection kept in three flags: eight combinations, four of them nonsense.
def struct Conn {
    connected as bool,
    loggedIn as bool,
    closing as bool
};

func send(cArg as Conn, line as string) {
    if (not $cArg.connected) {
        return "error: not connected";
    }
    if ($cArg.closing) {
        return "error: closing";
    }
    if (not $cArg.loggedIn and $line != "LOGIN") {
        return "error: log in first";
    }
    return "sent " + $line;
}

# Logged in and closing, but not connected: the type allows it.
def c as Conn init Conn{connected: false, loggedIn: true, closing: true};
io.printf("%s\n", send($c, "LIST"));
