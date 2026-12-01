---
theme: ember
ratio: 16:9
transition: none
---

# Infrastructure as code with Jennifer on MikroTik™ routers

![Jennifer](jennifer-logo.png)

Scripting the setup of new MikroTik™ devices with the RouterOS™ deck: desired
state in a file, a plan, a dry run, backup, apply, verify, roll back.

November 2026, by [@mplx](https://github.com/mplx).\
Rebased on **Jennifer 0.28.0**, December 2026

<!-- notes:
This talk builds one program, under two hundred lines of Jennifer, that
configures a fleet of small routers from files in a repository. Every piece of
code on the slides comes from that program, and every output block is what it
printed. The routers in the demo are a fake RouterOS API service on loopback
ports, written in Jennifer too, so the run is repeatable on a laptop; the
program itself does not know the difference.
-->

---

## Why infrastructure as code

- **Clicking in WinBox™** works for one router. For thirty branch offices it
  means thirty slightly different configurations, and nobody knows which.
- **A file per device** in a repository: reviewed, diffed, versioned.
- **A program** that reads the router, compares, and changes only what
  differs: run it again and nothing happens.
- **Same steps every time:** dry run, backup, apply, verify, roll back on error.

<!-- notes:
Small routers tend to be configured by hand, one at a time, and then drift:
someone fixes a DNS server on one box at night and forgets the others. The
idea of infrastructure as code is to write down the state you want, keep it in
version control, and let a program make the device match. The important word
is idempotent: the second run must change nothing, otherwise you cannot run
it on a schedule or from CI.
-->

---

## The decks

| Deck | What it is |
| --- | --- |
| `@deckyard/routeros` | the thick layer: typed verbs for 57 topics, input validated before sending, `plan` and `apply` |
| `@deckyard/mikrotik` | the wire client: sessions, sentences, tags, `/listen` streams |

```sh
jvc add @deckyard/routeros   # into vendor/deckyard/routeros/
```

```jennifer
import "@deckyard/routeros/" as mt;
```

<!-- notes:
Two decks are involved. The routeros deck from Deckyard is the one to program
against: about 470 verbs such as setIdentity, setDnsServers, addBridge, plus
generic getAll, add, set and remove for any menu path, and since 0.7.0 a
desired-state layer, plan and apply, which this talk is built on. It validates
input locally, so a typo fails before anything is sent. Underneath it speaks
the binary API through the @deckyard/mikrotik deck, which jvc vendors with it;
Jennifer 0.28.0 no longer bundles that client. You import routeros only.
-->

---

## Desired state: `devices/branch-07.toml`

```toml
name = "branch-07"
host = "10.7.0.1"
port = 8729
tls = true
identity = "branch-07"
dns = "9.9.9.9,149.112.112.112"
[[item]]
path = "/ip/address"
comment = "lan"
address = "10.7.0.1/24"
interface = "bridge"
```

<!-- notes:
The file says what the router should look like, not how to get there. Two
settings, identity and DNS, plus a list of items, each under a RouterOS menu
path with its attributes under their RouterOS names. The comment is the handle:
RouterOS ids change when an item is re-created, comments do not. The deck
stores it behind the prefix "iac:", and everything whose comment starts with
that prefix belongs to this program; everything else on the router, the
factory defaults included, is left alone. The demo files point host and port
at the local fake router, turn TLS off and allow the plain login; otherwise
they are the same. Note what is not in the file: no user, no password.
-->

---

## Loading it

```jennifer excerpt
$d.state[] = mt.Desired{menu: mt.singleMenu(mt.DNS_PATH),
    rows: [{"servers": toml.asString($doc, "/dns")}]};
for (def i in 0..toml.length($doc, "/item")) {
    def at as string init "/item/{$i}";
    def p as string init toml.asString($doc, $at + "/path");
    def row as map of string to string;
    for (def k in toml.keys($doc, $at)) {
        if ($k != "path") { $row[$k] = toml.asString($doc, $at + "/" + $k); }
    }
```

```jennifer excerpt
    $d.state[] = mt.Desired{menu: mt.menu($p, "comment"), rows: $rows[$p]};
```

<!-- notes:
TOML is Jennifer's config format and the toml library reads it with JSON
Pointer paths. The loader turns the file into the deck's desired state: one
mt.Desired per menu. Identity and DNS are single-row menus, one row each. The
items are grouped by path, every key but the path becomes a property, and each
path becomes a menu keyed by comment. The loader is strict: a missing key or a
number where a string belongs throws. Port and TLS default to api-ssl on 8729.
Everything lands in a plain struct, so the rest of the program never touches
TOML.
-->

---

## Connecting: api or api-ssl, secrets from the environment

```jennifer excerpt
def c as mt.Client init mt.connectWith(
    $d.host,
    $d.port,
    os.getEnv("MT_USER"),
    os.getEnv("MT_PASSWORD"),
    $d.tls,
    $d.allowInsecureAuth);
defer mt.disconnect($c);
```

- `mt.connectTLS(host, user, password)`: api-ssl on 8729, certificate verified
- plain API on 8728 only with `allowInsecureAuth`: the login in clear text, lab only
- a dedicated RouterOS user for the program, its password never in the repository

<!-- notes:
The credentials come from the environment: a CI secret, a systemd credential,
or a password manager that exports them. They are never in the device file, so
the repository can be read by everyone who reviews changes. Use api-ssl: the
plain API port sends the password in the clear on current RouterOS, and the
deck refuses it unless the last argument opts in. Give the
program its own RouterOS user, so you can see its changes in the router's log
and revoke it alone. The defer closes the session however the function exits.
-->

---

## Read, then compute the difference

```jennifer excerpt
def p as mt.Plan init mt.plan($c, OWNER, $d.state);
if (len($p.changes) == 0 and len($p.conflicts) == 0) { return ["in sync"]; }
```

Per menu: wanted but missing gives **add**, present but different gives **set**
(only the changed properties), owned (`iac:`) but no longer wanted gives
**remove**. A wanted key held by a row we do not own is a **conflict**.

<!-- notes:
mt.plan reads every menu of the desired state once and compares. Only rows
whose comment starts with the owner prefix count, so a hand-made rule is never
touched, and only the properties the file names are compared, so defaults and
counters are not drift. Each change carries the old values as well, which the
undo needs later. If the file wants a key that a row we do not own already
has, the plan lists a conflict and apply will refuse it, rather than take the
row over silently.
-->

---

## Dry run: the plan, nothing changed

```text
$ jennifer run converge.j --dry-run
branch-07  + /ip/firewall/address-list [mgmt] address=10.0.0.0/24 comment=iac:mgmt list=mgmt
branch-07  ~ /system/identity name=branch-07 (was MikroTik)
branch-07  ~ /ip/dns servers=9.9.9.9,149.112.112.112 (was 8.8.8.8)
branch-07  ~ /ip/address [lan] address=10.7.0.1/24 (was 10.7.0.1/16)
branch-07  - /ip/firewall/address-list [old-office]
branch-08  in sync
branch-09  + /ip/address [lan] address=10.9.0.1/24 comment=iac:lan interface=ether9
branch-10  unreachable: refused
```

<!-- notes:
This is the output of the real run against the fake routers, three lines of
branch-09 cut for space. The lines are the deck's formatPlan: plus for an add,
tilde for a set with the old value, minus for a remove, secrets redacted.
Branch-07 has drifted: a wrong prefix on its LAN address and an old
address-list entry that was removed from the file. Branch-08 already matches.
Branch-09 is new and needs everything. Branch-10 does not answer. The dry run
connects and reads, but never writes. Put this output in the merge request,
and let a reviewer approve exactly these lines.
-->

---

## Apply: backup first, undo on failure

```jennifer excerpt
mt.saveBackupWith($c, "iac-" + $stamp, os.getEnv("MT_BACKUP_PASSWORD"));
mt.apply($c, $p);                       # undoes and rethrows on a failure
if (len(mt.plan($c, OWNER, $d.state).changes) > 0) {
    throw Error{kind: "value", message: "not converged"};
}
```

- order: adds, sets, moves, then removes (a remove cannot be undone)
- on a failure: an add is removed, a set gets its old values back, in reverse
- the original error goes on unchanged; `mt.applyReport` returns it instead

<!-- notes:
Before the first write, an encrypted backup on the router; the deck checks that
the file appeared. Then mt.apply sends the plan. It keeps what it applied, and
if a step fails it undoes those steps backwards and rethrows the router's
error unchanged, so the caller still sees a MikrotikError. Removes go last
because a removed row cannot be put back exactly. Last, verify: plan again. An
empty plan is the proof that the router now matches the file.
-->

---

## Rollback in action

```text
$ MT_VERBOSE=1 jennifer run converge.j devices/branch-09.toml
mt> /system/backup/save name=iac-20261201-202120 password=<redacted>
mt> /file/print .proplist=.id,name ?name=iac-20261201-202120.backup
mt< 1 row
mt> /ip/firewall/address-list/add comment=iac:mgmt list=mgmt address=10.0.0.0/24
mt> /ip/address/add comment=iac:lan address=10.9.0.1/24 interface=ether9
mt> /ip/firewall/address-list/remove .id=*3
branch-09  refused, rolled back: input does not match any value of interface
```

<!-- notes:
Branch-09's file names ether9, which that router does not have. With
MT_VERBOSE the deck prints every command before sending it, with passwords
redacted; the four reads of the plan are cut here. The backup is saved and
checked, the address-list entry is added, the address is refused, and the
entry is removed again. Identity and DNS were never set: sets come after the
adds. The router is back where it was. The backup file is the last resort for what an
undo list cannot cover: restoring it reboots the router, so the deck leaves
that to the console.
-->

---

## Errors are typed structs

```jennifer excerpt
try {                                   # in runDevice()
    $r.lines = converge(load($file), $dryRun);
    $r.ok = true;
} catch (e) {
    if ($e.kind == "mikrotik") {        # mikrotik.MikrotikError
        $r.lines = ["refused, rolled back: " + $e.routerMessage];
    } elseif ($e.kind == "net") {       # net.NetError
        $r.lines = ["unreachable: " + $e.reason];
    } else {
        $r.lines = [$e.kind + ": " + $e.message];
    }
}
```

<!-- notes:
Each device ends in a report, so one failure never stops the others. Three
kinds matter. "routeros" is the deck's own validation: a bad name or
address, refused before any I/O. "mikrotik" is a mikrotik.MikrotikError: the
router answered with a trap, or the login failed; its fields carry the trap
category and the router's own message, so you never parse text. "net" is a
net.NetError: refused, reset, DNS, TLS, with sent and replied for retry
decisions. Match the kind first, then read the fields. Timeouts and closed
connections keep their generic kinds.
-->

---

## Many devices at once, at most four

```jennifer excerpt
for (def f in $files) { channel.send($jobs, $f); }
channel.close($jobs);
for (def n in 0..LIMIT) {
    $workers[] = spawn { return worker($jobs, $dryRun); };
}
```

```jennifer excerpt
while (true) {                          # in worker()
    try {
        $out[] = runDevice(channel.recv($jobs), $dryRun);
    } catch (e) {
        if ($e.kind != "closed") { throw $e; }
        return $out;
    }
}
```

<!-- notes:
A pool of LIMIT workers, each a spawn, all reading file names from one
buffered channel that holds every file and is then closed.
That caps the number of open API sessions, however many devices there are. Each
spawn gets its own copy of everything it uses, so workers share nothing but the
channel, and one slow or dead router never blocks the others: branch-10's
refused connection costs one worker a moment. A worker stops when recv reports
the drained channel with kind "closed". The main program waits for all
workers and prints the reports sorted by device name.
-->

---

## Run it, then run it again

```text
$ jennifer run converge.j; echo "exit $?"
branch-07  ~ /ip/address [lan] address=10.7.0.1/24 (was 10.7.0.1/16)
branch-07  applied 5 change(s), verified
branch-08  in sync
branch-09  refused, rolled back: input does not match any value of interface
branch-10  unreachable: refused
exit 1
$ jennifer run converge.j
branch-07  in sync
branch-08  in sync
```

<!-- notes:
The first run applies branch-07's five changes (four plan lines cut here) and
verifies them. The exit code is 1 because two devices failed, so CI or a
systemd timer notices. The second run changes nothing on branch-07: that is
idempotence, and it means the program can run every night to catch drift.
Fix branch-09's file, bring branch-10 back online, and the next run converges
them too. The second run's lines for those two are cut from the slide.
-->

---

## Take-aways and read more

- Desired state in files, secrets in the environment, ownership by comment
- Read, plan, dry run, back up, apply with undo, verify: the same every time
- Branch on the error's kind, read its fields
- The deck: [deckyard/deck-routeros](https://registry.jennifer-lang.dev/deck/deckyard/routeros),
  the wire client: [deckyard/deck-mikrotik](https://registry.jennifer-lang.dev/deck/deckyard/mikrotik)
- The language: [jennifer-lang.dev](https://jennifer-lang.dev/), this talk in
  the [Jennifer Academy](https://academy.jennifer-lang.dev/)

First given on Jennifer 0.27.0, November 2026; rebased on Jennifer 0.28.0,
December 2026.

<!-- notes:
The plan, the apply with undo and the drift check come from the routeros
deck; this program adds the device files, the fleet and the reports. The
deck's guide on infrastructure as code covers what the talk leaves out:
ordered menus such as the firewall, where the plan also moves rules, and
single-row menus. Its other guides cover the typed verbs for bridges, VLANs,
DHCP and WireGuard™, which make good next items for the device files. Test against a
lab router first: this program changes live network equipment.
-->
