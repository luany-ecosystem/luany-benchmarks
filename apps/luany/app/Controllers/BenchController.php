<?php

namespace App\Controllers;

use Luany\Core\Http\Response;
use Luany\Database\QueryBuilder;

class BenchController extends Controller
{
    public function json(): Response
    {
        return Response::json(['message' => 'Hello, World!']);
    }

    public function db(): Response
    {
        $row = (new QueryBuilder(app('connection')))->table('items')->where('id', random_int(1, 10000))->first();

        return Response::json($row);
    }

    public function view(): string
    {
        $start = random_int(1, 9990);
        $items = (new QueryBuilder(app('connection')))->table('items')->where('id', '>=', $start)->orderBy('id')->limit(10)->get();

        return view('bench', ['items' => $items]);
    }

    /** How many times shop() and items() really ran (bin/page-cache.php checks it). */
    public static int $renders = 0;

    /** A typical listing: a page of items, the total and a "most expensive" box, in the skeleton layout. */
    public function shop(int $n): string
    {
        return $this->listing($n, false);
    }

    /** The same listing with a form: its CSRF token needs the visitor's session. */
    public function form(int $n): string
    {
        return $this->listing($n, true);
    }

    private function listing(int $n, bool $form): string
    {
        self::$renders++;
        $items = fn (): QueryBuilder => (new QueryBuilder(app('connection')))->table('items');

        return view('shop', [
            'n'     => $n,
            'form'  => $form,
            'items' => $items()->where('id', '>', $n * 20)->orderBy('id')->limit(20)->get(),
            'total' => $items()->count(),
            'top'   => $items()->orderBy('price', 'desc')->limit(5)->get(),
        ]);
    }

    /** A trivial page: 20 rows from one query, no layout and no session. */
    public function items(int $n): string
    {
        self::$renders++;
        $items = (new QueryBuilder(app('connection')))->table('items')->where('id', '>', $n * 20)->orderBy('id')->limit(20)->get();

        return view('bench', ['items' => $items]);
    }
}
