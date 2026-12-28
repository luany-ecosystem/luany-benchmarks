<?php

use App\Controllers\BenchController;
use Luany\Core\Routing\Route;

Route::get('/json', [BenchController::class, 'json']);
Route::get('/db', [BenchController::class, 'db']);
Route::get('/view', [BenchController::class, 'view']);

// Page cache (luany/framework 1.17): the same pages with and without ->cache(). See bin/page-cache.sh.
Route::get('/shop/{n}', [BenchController::class, 'shop']);
Route::get('/shop-cached/{n}', [BenchController::class, 'shop'])->cache(ttl: 3600);
Route::get('/form/{n}', [BenchController::class, 'form']);
Route::get('/form-cached/{n}', [BenchController::class, 'form'])->cache(ttl: 3600);
Route::get('/items/{n}', [BenchController::class, 'items']);
Route::get('/items-cached/{n}', [BenchController::class, 'items'])->cache(ttl: 3600);
