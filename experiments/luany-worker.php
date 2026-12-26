<?php

// NAIVE FrankenPHP worker for the benchmark: boots once, then handles requests in a loop.
// Not safe for real use — session, CSRF token and static state survive between requests.

use Luany\Core\Http\Request;
use Luany\Framework\Http\Kernel;

ignore_user_abort(true);

$app    = require dirname(__DIR__) . '/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->boot();

$handler = static function () use ($kernel): void {
    $request  = Request::fromGlobals();
    $response = $kernel->handle($request);
    $response->send();
    $kernel->terminate($request, $response);
};

for ($n = 1; frankenphp_handle_request($handler); $n++) {
    if ($n % 1000 === 0) {
        gc_collect_cycles();
    }
}
