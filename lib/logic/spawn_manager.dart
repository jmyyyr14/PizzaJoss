import 'dart:math';

class SpawnManager {
  SpawnManager();

  final Random _random = Random();

  static const List<String> availableToppings = [
    'keju',
    'sosis',
    'daging',
    'tomat',
    'jamur',
    'paprika',
    'selada',
    'telur',
    'tuna',
  ];

  static const List<String> _menuItems = ['Pizza', 'Burger'];

  String generatePesanan(int level) {
    final menu = _menuItems[_random.nextInt(_menuItems.length)];
    final count = level == 1
        ? 2
        : level == 2
            ? 3
            : 4;

    final pool = List<String>.from(availableToppings)..shuffle(_random);
    final chosen = pool.take(count).toList();
    return '$menu dengan ${chosen.join(', ')}';
  }

  static String parseMenuFromPesanan(String pesanan) {
    final lower = pesanan.toLowerCase();
    if (lower.startsWith('burger')) return 'Burger';
    return 'Pizza';
  }

  static List<String> parseToppingFromPesanan(String pesanan) {
    const marker = 'dengan ';
    final idx = pesanan.toLowerCase().indexOf(marker);
    if (idx == -1) return const [];
    final raw = pesanan.substring(idx + marker.length);
    return raw
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
