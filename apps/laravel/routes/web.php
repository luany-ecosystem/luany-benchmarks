<?php

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/json', fn () => response()->json(['message' => 'Hello, World!']));

Route::get('/db', fn () => response()->json(DB::table('items')->find(random_int(1, 10000))));

Route::get('/view', function () {
    $items = DB::table('items')->where('id', '>=', random_int(1, 9990))->orderBy('id')->limit(10)->get();

    return view('bench', ['items' => $items]);
});
