use io;

def struct Line {
    item as string,
    qty as int,
    cents as int
};

func addLine(sum as int, l as Line) {
    def total as int init $sum + $l.qty * $l.cents;
    if ($l.qty >= 10) {
        $total = $total * 90 // 100;
    }
    return $total;
}

func invoiceTotal(lines as list of Line) {
    def sum as int init 0;
    for (def l in $lines) {
        $sum = addLine($sum, $l);
    }
    return $sum;
}

def order as list of Line init [
    Line{item: "pens", qty: 3, cents: 250},
    Line{item: "paper", qty: 10, cents: 400},
    Line{item: "stapler", qty: 1, cents: 1200}
];
io.printf("total: %d cents\n", invoiceTotal($order));
