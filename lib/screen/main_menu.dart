import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';
import '../helpers/level_progress.dart';
import '../level/level_config.dart';
import '../level/ui_level.dart';
import 'chatbot_screen.dart';

class MainMenu extends StatefulWidget {
  const MainMenu({super.key, this.onSwitchTab});

  final ValueChanged<int>? onSwitchTab;

  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _maxLevelUnlocked = 1;
  bool _showQuotes = true;
  String _dailyQuote = '';

  static const List<String> _quotesList = [
    'Setiap usaha besar dimulai dari keberanian melayani satu pelanggan pertama.',
    'Pelayanan ramah dan kualitas konsisten adalah promosi terbaik.',
    'Catat pemasukan dan pengeluaran setiap hari agar usaha tetap sehat.',
    'Kesalahan saat belajar adalah bahan bakar untuk strategi yang lebih baik.',
    'Kreativitas mengubah bahan sederhana menjadi produk bernilai tinggi.',
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardState() async {
    final maxLevel = await LevelProgress.getMaxLevelUnlocked();
    final prefs = await SharedPreferences.getInstance();
    final showQuotes = prefs.getBool('quotes_harian') ?? true;
    final daySeed = DateTime.now().day + DateTime.now().month * 31;
    final quote = _quotesList[Random(daySeed).nextInt(_quotesList.length)];

    if (!mounted) return;
    setState(() {
      _maxLevelUnlocked = maxLevel;
      _showQuotes = showQuotes;
      _dailyQuote = quote;
    });
  }

  Future<void> _openLevelSelect() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const UiLevel()),
    );
    await _loadDashboardState();
  }

  @override
  Widget build(BuildContext context) {
    final filteredLevels = LevelConfig.all.where((cfg) {
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();
      return cfg.title.toLowerCase().contains(q) ||
          cfg.subtitle.toLowerCase().contains(q);
    }).toList();

    return SunnyPageScaffold(
      title: 'PIZZA JOSS',
      body: RefreshIndicator(
        color: AppColors.ink,
        backgroundColor: AppColors.primary,
        onRefresh: _loadDashboardState,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari level atau latihan wirausaha...',
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close_rounded, color: AppColors.inkMuted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : const Icon(Icons.search_rounded, color: AppColors.inkMuted),
              ),
            ),
            const SizedBox(height: 16),
            _buildHeroBanner(),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                QuickActionIcon(
                  icon: Icons.menu_book_rounded,
                  label: 'Materi',
                  onTap: () => widget.onSwitchTab?.call(1),
                ),
                QuickActionIcon(
                  icon: Icons.videogame_asset_rounded,
                  label: 'Game',
                  onTap: _openLevelSelect,
                ),
                QuickActionIcon(
                  icon: Icons.smart_toy_outlined,
                  label: 'Chatbot',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ChatbotScreen()),
                    );
                  },
                ),
                QuickActionIcon(
                  icon: Icons.emoji_events_outlined,
                  label: 'Peringkat',
                  onTap: () => widget.onSwitchTab?.call(2),
                ),
              ],
            ),
            if (_showQuotes && _dailyQuote.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.cornerBlob,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: AppColors.ink,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _dailyQuote,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            SectionHeader(
              title: 'REKOMENDASI',
              actionLabel: 'Lihat semua',
              onAction: _openLevelSelect,
            ),
            const SizedBox(height: 12),
            if (filteredLevels.isEmpty)
              StatePlaceholderView.empty(
                icon: Icons.search_off_rounded,
                title: 'Tidak Ditemukan',
                message: 'Coba kata kunci lain seperti Pemula atau Menengah.',
                actionLabel: 'Reset Pencarian',
                onAction: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              )
            else
              ...filteredLevels.map((cfg) {
                final unlocked = cfg.levelNumber <= _maxLevelUnlocked;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: HorizontalContentCard(
                    leading: Container(
                      color: unlocked ? AppColors.cornerBlob : AppColors.inputFill,
                      padding: const EdgeInsets.all(10),
                      child: Image.asset(
                        cfg.levelNumber == 2
                            ? 'assets/images/burger_base.png'
                            : 'assets/images/pizza_base.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    title: cfg.title,
                    subtitle: cfg.subtitle,
                    highlightText: unlocked
                        ? '${cfg.targetCustomers} pelanggan'
                        : 'Terkunci',
                    ctaLabel: unlocked ? 'Mainkan' : 'Terkunci',
                    ctaEnabled: unlocked,
                    onCtaTap: unlocked ? _openLevelSelect : null,
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x181C1C1E),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Petualangan\nPizzaJoss',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kelola kedai pizza & latih jiwa wirausaha',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _openLevelSelect,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    minimumSize: const Size(116, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text(
                    'Mulai Main',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1,
                child: Image.asset(
                  'assets/images/banner_mascot.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/pizza_base.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
