<?php
// Page cache, in-process: Kernel handle() + terminate() + reset(), as a worker runs it.
// Runs inside the runtime container with the app at /app (see page-cache.sh).
// Nothing is printed until the end: under the CLI, session_start() fails once there is output.

use App\Controllers\BenchController;
use Luany\Core\Http\Request;
use Luany\Framework\Http\Kernel;

set_error_handler(static function (int $level, string $message, string $file, int $line): bool {
    if ((error_reporting() & $level) === 0) {
        return true; // silenced with @
    }
    throw new ErrorException($message, 0, $level, $file, $line); // a hidden warning would falsify the figures
});

$app = require '/app/bootstrap/app.php';
$kernel = $app->make(Kernel::class);
$kernel->boot();

$run = static function (string $uri, ?string $session) use ($kernel): array {
    $_COOKIE = $session === null ? [] : [session_name() => $session];
    $request = new Request('GET', $uri, headers: ['Host' => 'localhost'], cookies: $_COOKIE);
    $start = hrtime(true);
    $response = $kernel->handle($request);
    $id = session_status() === PHP_SESSION_ACTIVE ? session_id() : null;
    $kernel->terminate($request, $response);
    $kernel->reset();
    $ns = hrtime(true) - $start;
    if ($response->getStatusCode() !== 200) {
        throw new RuntimeException("{$uri}: status {$response->getStatusCode()}");
    }

    return [$ns, $id];
};

$cases = [
    // label, uri, visitor (known = has a session, new = no cookie), expects a session, expects the cache
    ['listing  rendered    known visitor', '/shop/7', 'known', true, false],
    ['listing  from cache  known visitor', '/shop-cached/7', 'known', true, true],
    ['listing  rendered    new visitor', '/shop/7', 'new', true, false],
    ['listing  from cache  new visitor', '/shop-cached/7', 'new', true, true],
    ['trivial  rendered    no session', '/items/7', 'new', false, false],
    ['trivial  from cache  no session', '/items-cached/7', 'new', false, true],
];
$withSession = !in_array('--no-session', $argv, true); // the layout no longer opens one

[, $known] = $run('/shop/7', null);
$n = 1000;
$rounds = 3;
$times = [];
for ($round = 0; $round < $rounds; $round++) { // interleaved, so a slow moment hits every case
    foreach ($cases as $c => [$label, $uri, $visitor, $session, $cached]) {
        $cookie = $visitor === 'known' ? $known : null;
        for ($i = 0; $i < 100; $i++) {
            $run($uri, $cookie);
        }
        $before = BenchController::$renders;
        for ($i = 0; $i < $n; $i++) {
            [$times[$c][], $id] = $run($uri, $cookie);
            if (($id !== null) !== ($session && $withSession)) {
                throw new RuntimeException("{$label}: session " . ($id === null ? 'not opened' : 'opened'));
            }
        }
        if (BenchController::$renders - $before !== ($cached ? 0 : $n)) {
            throw new RuntimeException("{$label}: rendered " . (BenchController::$renders - $before) . " of {$n}");
        }
    }
}

$out = "# in-process, {$rounds} × {$n} requests per case · µs\n";
$p50 = [];
foreach ($cases as $c => [$label]) {
    sort($times[$c]);
    $total = count($times[$c]);
    $p50[$c] = $times[$c][intdiv($total, 2)] / 1000;
    $out .= sprintf("%-38s p50 %8.1f   p90 %8.1f\n", $label, $p50[$c], $times[$c][intdiv($total * 9, 10)] / 1000);
}
$out .= sprintf("faster from the cache: listing %.1f× (known) %.1f× (new), trivial %.1f×\n", $p50[0] / $p50[1], $p50[2] / $p50[3], $p50[4] / $p50[5]);
echo $out;
