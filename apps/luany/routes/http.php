<?php

use App\Controllers\BenchController;
use Luany\Core\Routing\Route;

Route::get('/json', [BenchController::class, 'json']);
Route::get('/db', [BenchController::class, 'db']);
Route::get('/view', [BenchController::class, 'view']);
