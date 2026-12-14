import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';
import '../services/leaderboard_service.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  static const List<String> _kelasTabs = [
    '7A',
    '7B',
    '7C',
    '7D',
    '8A',
    '8B',
    '8C',
    '8D',
    '9A',
    '9B',
    '9C',
    '9D',
  ];

  int _selectedTab = 0;
  bool _isLoading = true;
  String? _errorMessage;
  List<LeaderboardEntry> _allEntries = [];

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  Future<void> _fetchLeaderboard() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await LeaderboardService.fetchLeaderboard();
      if (!mounted) return;
      setState(() {
        _allEntries = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<LeaderboardEntry> get _filteredEntries {
    final target = _kelasTabs[_selectedTab];
    return _allEntries.where((e) => e.kelas.toUpperCase() == target).toList();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _filteredEntries;

    return SunnyPageScaffold(
      title: 'PERINGKAT',
      trailing: IconButton(
        tooltip: 'Muat ulang peringkat',
        onPressed: _isLoading ? null : _fetchLeaderboard,
        icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
      ),
      body: Column(
        children: [
          CategoryTabBar(
            tabs: _kelasTabs,
            selectedIndex: _selectedTab,
            onSelected: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.ink,
              backgroundColor: AppColors.primary,
              onRefresh: _fetchLeaderboard,
              child: _buildBody(entries),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<LeaderboardEntry> entries) {
    if (_isLoading) {
      return StatePlaceholderView.loadingSkeleton();
    }

    if (_errorMessage != null) {
      return StatePlaceholderView.error(
        title: 'Gagal Memuat Peringkat',
        message: _errorMessage!,
        onRetry: _fetchLeaderboard,
      );
    }

    if (entries.isEmpty) {
      return StatePlaceholderView.empty(
        icon: Icons.emoji_events_outlined,
        title: 'Belum Ada Skor',
        message:
            'Belum ada data peringkat untuk kelas ${_kelasTabs[_selectedTab]}.',
        actionLabel: 'Muat Ulang',
        onAction: _fetchLeaderboard,
      );
    }

    final topThree = entries.take(3).toList();
    final rest = entries.skip(3).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _PodiumCard(topThree: topThree),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 18),
          const SectionHeader(title: 'PERINGKAT LAINNYA'),
          const SizedBox(height: 12),
          ...List.generate(rest.length, (index) {
            final item = rest[index];
            final rank = index + 4;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: HorizontalContentCard(
                leading: Container(
                  color: AppColors.cornerBlob,
                  alignment: Alignment.center,
                  child: Text(
                    '#$rank',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                title: item.namaSiswa,
                subtitle:
                    'Kelas ${item.kelas} (${item.semester.isEmpty ? "Umum" : item.semester})',
                highlightText: '${item.totalSkor} poin',
                ctaLabel: 'Detail',
                onCtaTap: () => _showDetailDialog(item, rank),
              ),
            );
          }),
        ],
      ],
    );
  }

  void _showDetailDialog(LeaderboardEntry entry, int rank) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          '#$rank ${entry.namaSiswa}',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kelas: ${entry.kelas}', style: AppTextStyles.cardSubtitle()),
            const SizedBox(height: 10),
            Text(
              'Level 1: Game ${entry.skorGameLevel1}, Kuis ${entry.skorKuisLevel1}',
            ),
            Text(
              'Level 2: Game ${entry.skorGameLevel2}, Kuis ${entry.skorKuisLevel2}',
            ),
            Text(
              'Level 3: Game ${entry.skorGameLevel3}, Kuis ${entry.skorKuisLevel3}',
            ),
            const SizedBox(height: 10),
            Text(
              'Total Skor: ${entry.totalSkor}',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({required this.topThree});

  final List<LeaderboardEntry> topThree;

  String _initialOf(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x161C1C1E),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (topThree.length > 1)
            Expanded(
              child: _PodiumColumn(
                rank: 2,
                entry: topThree[1],
                initial: _initialOf(topThree[1].namaSiswa),
                barHeight: 54,
              ),
            )
          else
            const Expanded(child: SizedBox()),
          const SizedBox(width: 8),
          Expanded(
            child: _PodiumColumn(
              rank: 1,
              entry: topThree[0],
              initial: _initialOf(topThree[0].namaSiswa),
              barHeight: 74,
            ),
          ),
          const SizedBox(width: 8),
          if (topThree.length > 2)
            Expanded(
              child: _PodiumColumn(
                rank: 3,
                entry: topThree[2],
                initial: _initialOf(topThree[2].namaSiswa),
                barHeight: 42,
              ),
            )
          else
            const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.rank,
    required this.entry,
    required this.initial,
    required this.barHeight,
  });

  final int rank;
  final LeaderboardEntry entry;
  final String initial;
  final double barHeight;

  @override
  Widget build(BuildContext context) {
    final isFirst = rank == 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: isFirst ? 26 : 21,
          backgroundColor: isFirst ? AppColors.accent : AppColors.card,
          child: Text(
            initial,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isFirst ? 20 : 16,
              fontWeight: FontWeight.w900,
              color: isFirst ? Colors.white : AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.namaSiswa,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${entry.totalSkor} pts',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.ink.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: barHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '#$rank',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isFirst ? AppColors.accent : AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}
