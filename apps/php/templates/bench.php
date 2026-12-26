<!DOCTYPE html>
<html><head><title>Items</title></head><body>
<table>
<tr><th>id</th><th>name</th><th>price</th></tr>
<?php foreach ($items as $item): ?>
<tr><td><?= htmlspecialchars((string) $item['id']) ?></td><td><?= htmlspecialchars($item['name']) ?></td><td><?= number_format((float) $item['price'], 2) ?></td></tr>
<?php endforeach ?>
</table>
</body></html>
