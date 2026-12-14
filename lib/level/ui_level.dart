import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';
import '../helpers/level_progress.dart';
import 'game_level_screen.dart';
import 'level_config.dart';

class UiLevel extends StatefulWidget {
  const UiLevel({super.key});

  @override
  State<UiLevel> createState() => _UiLevelState();
}

class _UiLevelState extends State<UiLevel> {
  int _maxLevelUnlocked = 1;
  String _namaSiswa = '';
  String _kelasSiswa = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final maxLevel = await LevelProgress.getMaxLevelUnlocked();
    final prefs = await SharedPreferences.getInstance();
    final nama = prefs.getString('nama_siswa') ?? '';
    final kelas = prefs.getString('kelas_siswa') ?? '';
    if (!mounted) return;
    setState(() {
      _maxLevelUnlocked = maxLevel;
      _namaSiswa = nama;
      _kelasSiswa = kelas;
      _loading = false;
    });

    if (nama.trim().isEmpty || kelas.trim().isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openProfileDialog();
        }
      });
    }
  }

  Future<void> _openProfileDialog() async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: _namaSiswa.isNotEmpty,
      builder: (_) => const InputNamaKelasDialog(),
    );
    if (saved == true && mounted) {
      await _loadState();
    }
  }

  Future<void> _playLevel(LevelConfig config) async {
    if (_namaSiswa.trim().isEmpty || _kelasSiswa.trim().isEmpty) {
      await _openProfileDialog();
      if (!mounted || _namaSiswa.trim().isEmpty) return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameLevelScreen(config: config)),
    );
    if (!mounted) return;
    await _loadState();
  }

  @override
  Widget build(BuildContext context) {
    final completed = LevelProgress.completedLevelsFromMax(_maxLevelUnlocked);
    final progressPercent = ((completed / 3) * 100).round();
    final starsEarned = completed * 3;

    return SunnyPageScaffold(
      title: 'PILIH LEVEL',
      showBack: true,
      body: _loading
          ? StatePlaceholderView.loadingSkeleton(count: 3)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _ProfileBannerCard(
                  namaSiswa: _namaSiswa,
                  kelasSiswa: _kelasSiswa,
                  onEdit: _openProfileDialog,
                ),
                const SizedBox(height: 14),
                _ProgressSummaryCard(
                  completedLevels: completed,
                  progressPercent: progressPercent,
                  starsEarned: starsEarned,
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'DAFTAR LEVEL'),
                const SizedBox(height: 12),
                ...LevelConfig.all.map((cfg) {
                  final unlocked = cfg.levelNumber <= _maxLevelUnlocked;
                  final cleared = cfg.levelNumber < _maxLevelUnlocked;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HorizontalContentCard(
                      leading: Container(
                        color: unlocked
                            ? AppColors.cornerBlob
                            : AppColors.inputFill,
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
                      highlightText: cleared
                          ? 'Selesai (${cfg.targetCustomers} pesanan)'
                          : unlocked
                              ? '${cfg.durationSeconds}s | ${cfg.targetCustomers} pelanggan'
                              : 'Selesaikan level sebelumnya',
                      ctaLabel: unlocked ? 'Main' : 'Terkunci',
                      ctaEnabled: unlocked,
                      onCtaTap: unlocked ? () => _playLevel(cfg) : null,
                    ),
                  );
                }),
              ],
            ),
    );
  }
}

class _ProfileBannerCard extends StatelessWidget {
  const _ProfileBannerCard({
    required this.namaSiswa,
    required this.kelasSiswa,
    required this.onEdit,
  });

  final String namaSiswa;
  final String kelasSiswa;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final hasProfile = namaSiswa.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.cornerBlob,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.person_rounded, color: AppColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasProfile ? namaSiswa : 'Profil Belum Diisi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardTitle(),
                ),
                Text(
                  hasProfile ? 'Kelas $kelasSiswa' : 'Isi nama & kelas sebelum bermain',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.cardSubtitle(),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(hasProfile ? 'Ubah' : 'Isi Profil'),
          ),
        ],
      ),
    );
  }
}

class _ProgressSummaryCard extends StatelessWidget {
  const _ProgressSummaryCard({
    required this.completedLevels,
    required this.progressPercent,
    required this.starsEarned,
  });

  final int completedLevels;
  final int progressPercent;
  final int starsEarned;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatCell(
              label: 'Progres',
              value: '$progressPercent%',
            ),
          ),
          Container(
            width: 1,
            height: 32,
            color: AppColors.ink.withValues(alpha: 0.15),
          ),
          Expanded(
            child: _StatCell(
              label: 'Selesai',
              value: '$completedLevels / 3',
            ),
          ),
          Container(
            width: 1,
            height: 32,
            color: AppColors.ink.withValues(alpha: 0.15),
          ),
          Expanded(
            child: _StatCell(
              label: 'Bintang',
              value: '$starsEarned / 9',
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.ink.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}

class InputNamaKelasDialog extends StatefulWidget {
  const InputNamaKelasDialog({super.key});

  @override
  State<InputNamaKelasDialog> createState() => _InputNamaKelasDialogState();
}

class _InputNamaKelasDialogState extends State<InputNamaKelasDialog> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _tahunController = TextEditingController(text: '2025/2026');

  String _selectedKelas = '7A';
  String _selectedSemester = 'Ganjil';

  static const List<String> _kelasList = [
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

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final nama = prefs.getString('nama_siswa') ?? '';
    final kelas = prefs.getString('kelas_siswa') ?? '7A';
    final tahun = prefs.getString('tahun_ajaran') ?? '2025/2026';
    final semester = prefs.getString('semester') ?? 'Ganjil';

    setState(() {
      _namaController.text = nama;
      if (_kelasList.contains(kelas)) _selectedKelas = kelas;
      _tahunController.text = tahun;
      if (semester == 'Ganjil' || semester == 'Genap') {
        _selectedSemester = semester;
      }
    });
  }

  @override
  void dispose() {
    _namaController.dispose();
    _tahunController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nama_siswa', _namaController.text.trim());
    await prefs.setString('kelas_siswa', _selectedKelas);
    await prefs.setString('tahun_ajaran', _tahunController.text.trim());
    await prefs.setString('semester', _selectedSemester);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Data Pemain',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Digunakan untuk mencatat skor Anda di papan peringkat.',
                style: AppTextStyles.cardSubtitle(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _namaController,
                maxLength: 40,
                decoration: const InputDecoration(
                  hintText: 'Nama lengkap siswa',
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Masukkan minimal 2 karakter.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedKelas,
                decoration: const InputDecoration(labelText: 'Kelas'),
                items: _kelasList
                    .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedKelas = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedSemester,
                decoration: const InputDecoration(labelText: 'Semester'),
                items: const [
                  DropdownMenuItem(value: 'Ganjil', child: Text('Ganjil')),
                  DropdownMenuItem(value: 'Genap', child: Text('Genap')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedSemester = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _tahunController,
                maxLength: 12,
                decoration: const InputDecoration(
                  labelText: 'Tahun Ajaran',
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Tahun ajaran wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _save,
                child: const Text('Simpan Data'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
