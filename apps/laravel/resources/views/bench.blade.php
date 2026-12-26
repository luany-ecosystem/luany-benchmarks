<!DOCTYPE html>
<html><head><title>Items</title></head><body>
<table>
<tr><th>id</th><th>name</th><th>price</th></tr>
@foreach($items as $item)
<tr><td>{{ $item->id }}</td><td>{{ $item->name }}</td><td>{{ number_format((float) $item->price, 2) }}</td></tr>
@endforeach
</table>
</body></html>
