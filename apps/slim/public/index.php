<?php

use Psr\Http\Message\ResponseInterface as Response;
use Psr\Http\Message\ServerRequestInterface as Request;
use Slim\Factory\AppFactory;
use Slim\Views\PhpRenderer;

require __DIR__ . '/../vendor/autoload.php';

$app = AppFactory::create();

$pdo = static function (): PDO {
    static $pdo;
    return $pdo ??= new PDO('sqlite:/bench/bench.sqlite', options: [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC]);
};

$json = static function (Response $response, mixed $data): Response {
    $response->getBody()->write(json_encode($data, JSON_THROW_ON_ERROR));
    return $response->withHeader('Content-Type', 'application/json');
};

$app->get('/json', fn (Request $rq, Response $rs) => $json($rs, ['message' => 'Hello, World!']));

$app->get('/db', function (Request $rq, Response $rs) use ($pdo, $json) {
    $st = $pdo()->prepare('SELECT * FROM items WHERE id = ?');
    $st->execute([random_int(1, 10000)]);
    return $json($rs, $st->fetch());
});

$app->get('/view', function (Request $rq, Response $rs) use ($pdo) {
    $st = $pdo()->prepare('SELECT * FROM items WHERE id >= ? ORDER BY id LIMIT 10');
    $st->execute([random_int(1, 9990)]);
    return (new PhpRenderer(__DIR__ . '/../templates'))->render($rs, 'bench.php', ['items' => $st->fetchAll()]);
});

$app->run();
