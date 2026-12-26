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
        $row = (new QueryBuilder(app('connection')))->table('items')->where('id', '=', random_int(1, 10000))->first();

        return Response::json($row);
    }

    public function view(): string
    {
        $start = random_int(1, 9990);
        $items = (new QueryBuilder(app('connection')))->table('items')->where('id', '>=', $start)->orderBy('id')->limit(10)->get();

        return view('bench', ['items' => $items]);
    }
}
