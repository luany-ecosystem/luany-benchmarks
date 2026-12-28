<?php

// Creates data/bench.sqlite: table items(id, name, price) with 10 000 rows.

$file = __DIR__ . '/bench.sqlite';
@unlink($file);
$pdo = new PDO('sqlite:' . $file);
$pdo->exec('CREATE TABLE items (id INTEGER PRIMARY KEY, name TEXT NOT NULL, price REAL NOT NULL)');
$pdo->exec('CREATE INDEX items_price ON items (price)'); // the listing orders by it
$pdo->beginTransaction();
$insert = $pdo->prepare('INSERT INTO items (id, name, price) VALUES (?, ?, ?)');
for ($i = 1; $i <= 10000; $i++) {
    $insert->execute([$i, "Item {$i}", round($i * 1.37, 2)]);
}
$pdo->commit();
echo "data/bench.sqlite: 10000 rows\n";
