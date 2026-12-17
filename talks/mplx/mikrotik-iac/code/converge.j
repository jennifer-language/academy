#!/usr/bin/env -S jennifer run
# Converge MikroTik routers to the desired state in devices/*.toml: read,
# plan, dry run, back up, apply with undo, verify.
#   jennifer run converge.j [--dry-run] [devices/x.toml ...]
# Credentials from the environment: MT_USER, MT_PASSWORD and
# MT_BACKUP_PASSWORD; MT_VERBOSE=1 prints every command sent.

use io;
use os;
use fs;
use path;
use toml;
use maps;
use lists;
use strings;
use time;
use channel;
use task;

import "@deckyard/routeros/" as mt;

def const LIMIT as int init 4; # devices converged at once
def const OWNER as string init "iac:"; # comment prefix of our rows

def struct Device {
    name as string,
    host as string,
    port as int,
    tls as bool,
    allowInsecureAuth as bool,
    state as list of mt.Desired
};

def struct Report {
    name as string,
    ok as bool,
    lines as list of string
};

# --- loading the desired state ---

func optionalBool(doc as toml.Value, at as string, fallback as bool) {
    if (toml.has($doc, $at)) {
        return toml.asBool($doc, $at);
    }
    return $fallback;
}

func load(file as string) {
    def doc as toml.Value init toml.decode(fs.readString($file));
    def d as Device init Device{
        name: toml.asString($doc, "/name"),
        host: toml.asString($doc, "/host"),
        port: 8729,
        tls: optionalBool($doc, "/tls", true),
        allowInsecureAuth: optionalBool($doc, "/allowInsecureAuth", false),
        state: []
    };
    if (toml.has($doc, "/port")) {
        $d.port = toml.asInt($doc, "/port");
    }
    $d.state[] = mt.Desired{
        menu: mt.singleMenu(mt.SYSTEM_IDENTITY_PATH),
        rows: [{"name": toml.asString($doc, "/identity")}]
    };
    $d.state[] = mt.Desired{
        menu: mt.singleMenu(mt.DNS_PATH),
        rows: [{"servers": toml.asString($doc, "/dns")}]
    };
    def paths as list of string;
    def rows as map of string to list of map of string to string;
    for (def i in 0..toml.length($doc, "/item")) {
        def at as string init "/item/{$i}";
        def p as string init toml.asString($doc, $at + "/path");
        def row as map of string to string;
        for (def k in toml.keys($doc, $at)) {
            if ($k != "path") {
                $row[$k] = toml.asString($doc, $at + "/" + $k);
            }
        }
        if (not lists.contains($paths, $p)) {
            $paths[] = $p;
            $rows[$p] = [];
        }
        $rows[$p][] = $row;
    }
    for (def p in $paths) {
        $d.state[] = mt.Desired{menu: mt.menu($p, "comment"), rows: $rows[$p]};
    }
    return $d;
}

# --- one device: plan, dry run, back up, apply, verify ---

func converge(d as Device, dryRunArg as bool) {
    def c as mt.Client init mt.connectWith(
        $d.host,
        $d.port,
        os.getEnv("MT_USER"),
        os.getEnv("MT_PASSWORD"),
        $d.tls,
        $d.allowInsecureAuth);
    defer mt.disconnect($c);
    def p as mt.Plan init mt.plan($c, OWNER, $d.state);
    if (len($p.changes) == 0 and len($p.conflicts) == 0) {
        return ["in sync"];
    }
    def lines as list of string init strings.split(strings.trimRight(mt.formatPlan($p)), "\n");
    if ($dryRunArg) {
        return $lines;
    }
    def stamp as string init time.format(time.now(), "%Y%m%d-%H%M%S");
    mt.saveBackupWith($c, "iac-" + $stamp, os.getEnv("MT_BACKUP_PASSWORD"));
    mt.apply($c, $p); # undoes and rethrows on a failure
    if (len(mt.plan($c, OWNER, $d.state).changes) > 0) {
        throw Error{kind: "value", message: "not converged"};
    }
    $lines[] = "applied {len($p.changes)} change(s), verified";
    return $lines;
}

func runDevice(file as string, dryRunArg as bool) {
    def r as Report init Report{
        name: strings.replace(path.base($file), ".toml", ""),
        ok: false,
        lines: []
    };
    try { # in runDevice()
        $r.lines = converge(load($file), $dryRunArg);
        $r.ok = true;
    } catch (e) {
        if ($e.kind == "mikrotik") { # mikrotik.MikrotikError
            $r.lines = ["refused, rolled back: " + $e.routerMessage];
        } elseif ($e.kind == "net") { # net.NetError
            $r.lines = ["unreachable: " + $e.reason];
        } else {
            $r.lines = [$e.kind + ": " + $e.message];
        }
    }
    return $r;
}

func worker(jobsArg as channel of string, dryRunArg as bool) {
    def out as list of Report;
    while (true) { # in worker()
        try {
            $out[] = runDevice(channel.recv($jobsArg), $dryRunArg);
        } catch (e) {
            if ($e.kind != "closed") {
                throw $e;
            }
            return $out;
        }
    }
}

# --- many devices at once, at most LIMIT ---

def dryRun as bool init false;
def files as list of string;
for (def a in os.ARGS[1..]) {
    if ($a == "--dry-run") {
        $dryRun = true;
    } else {
        $files[] = $a;
    }
}
if (len($files) == 0) {
    for (def f in lists.sort(fs.list("devices"))) {
        if (strings.endsWith($f, ".toml")) {
            $files[] = "devices/" + $f;
        }
    }
}

def jobs as channel of string init channel.make(len($files));
def workers as list of task of list of Report;
for (def f in $files) {
    channel.send($jobs, $f);
}
channel.close($jobs);
for (def n in 0..LIMIT) {
    $workers[] = spawn {
        return worker($jobs, $dryRun);
    };
}

def reports as map of string to Report;
for (def w in $workers) {
    for (def r in task.wait($w)) {
        $reports[$r.name] = $r;
    }
}
def failed as int init 0;
for (def name in lists.sort(maps.keys($reports))) {
    for (def line in $reports[$name].lines) {
        io.printf("%s  %s\n", $name, $line);
    }
    if (not $reports[$name].ok) {
        $failed = $failed + 1;
    }
}
if ($failed > 0) {
    exit 1;
}
