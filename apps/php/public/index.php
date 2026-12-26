<?php

// Plain PHP baseline: no framework, same three endpoints. The ceiling the frameworks are measured against.

declare(strict_types=1);

function db(): PDO
{
    static $pdo;
    return $pdo ??= new PDO('sqlite:/bench/bench.sqlite', options: [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
}

function json(mixed $data): void
{
    header('Content-Type: application/json');
    echo json_encode($data, JSON_THROW_ON_ERROR);
}

switch (parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH)) {
    case '/json':
        json(['message' => 'Hello, World!']);
        break;

    case '/db':
        $st = db()->prepare('SELECT * FROM items WHERE id = ?');
        $st->execute([random_int(1, 10000)]);
        json($st->fetch());
        break;

    case '/view':
        $st = db()->prepare('SELECT * FROM items WHERE id >= ? ORDER BY id LIMIT 10');
        $st->execute([random_int(1, 9990)]);
        $items = $st->fetchAll();
        require __DIR__ . '/../templates/bench.php';
        break;

    default:
        http_response_code(404);
        echo 'Not found';
}
