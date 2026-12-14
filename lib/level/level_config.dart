class LevelConfig {
  const LevelConfig({
    required this.levelNumber,
    required this.title,
    required this.subtitle,
    required this.durationSeconds,
    required this.targetCustomers,
    required this.initialLives,
  });

  final int levelNumber;
  final String title;
  final String subtitle;
  final int durationSeconds;
  final int targetCustomers;
  final int initialLives;

  static const LevelConfig level1 = LevelConfig(
    levelNumber: 1,
    title: 'Level 1: Pemula',
    subtitle: 'Pesanan 2 topping, tempo santai',
    durationSeconds: 120,
    targetCustomers: 10,
    initialLives: 3,
  );

  static const LevelConfig level2 = LevelConfig(
    levelNumber: 2,
    title: 'Level 2: Menengah',
    subtitle: 'Pesanan 3 topping, waktu lebih singkat',
    durationSeconds: 100,
    targetCustomers: 12,
    initialLives: 3,
  );

  static const LevelConfig level3 = LevelConfig(
    levelNumber: 3,
    title: 'Level 3: Ahli',
    subtitle: 'Pesanan 4 topping, tantangan cepat',
    durationSeconds: 85,
    targetCustomers: 14,
    initialLives: 3,
  );

  static const List<LevelConfig> all = [level1, level2, level3];
}
