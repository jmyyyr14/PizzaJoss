import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../helpers/level_progress.dart';
import '../logic/customer_manager.dart';
import '../logic/spawn_manager.dart';
import '../models/customer.dart';
import '../quiz/quiz_data.dart';
import '../quiz/quiz_popup.dart';
import '../services/audio_service.dart';
import '../services/leaderboard_service.dart';
import 'level_config.dart';

class GameLevelScreen extends StatefulWidget {
  const GameLevelScreen({super.key, required this.config});

  final LevelConfig config;

  @override
  State<GameLevelScreen> createState() => _GameLevelScreenState();
}

class _GameLevelScreenState extends State<GameLevelScreen>
    with SingleTickerProviderStateMixin {
  final SpawnManager _spawnManager = SpawnManager();
  late final CustomerManager _customerManager;
  late final AnimationController _plateAnimController;
  late final Animation<double> _plateScaleAnim;

  Timer? _gameTimer;
  DateTime? _startTime;

  int _score = 0;
  int _scoreKuis = 0;
  int _lives = 3;
  int _remainingSeconds = 120;
  int _servedCustomers = 0;
  int _quizIndex = 0;

  bool _isPaused = false;
  bool _isSubmitting = false;
  bool _isGameEnded = false;
  bool _isMusicOn = true;

  Customer? _activeCustomer;
  String _currentMenu = 'Pizza';
  List<String> _requiredToppings = [];
  final List<String> _selectedToppings = [];
  List<QuizQuestion> _shuffledQuizzes = [];

  static const Map<String, String> _toppingLabels = {
    'keju': 'Keju',
    'sosis': 'Sosis',
    'daging': 'Daging',
    'tomat': 'Tomat',
    'jamur': 'Jamur',
    'paprika': 'Paprika',
    'selada': 'Selada',
    'telur': 'Telur',
    'tuna': 'Tuna',
  };

  @override
  void initState() {
    super.initState();
    _customerManager = CustomerManager(_spawnManager);
    _plateAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _plateScaleAnim = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(
        parent: _plateAnimController,
        curve: Curves.easeOutBack,
      ),
    );
    _isMusicOn = AudioService.instance.isMusicEnabled;
    AudioService.instance.playBgm();
    _startNewGame();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _plateAnimController.dispose();
    super.dispose();
  }

  void _startNewGame() {
    _gameTimer?.cancel();
    final rng = Random();
    final bank = quizBankForLevel(widget.config.levelNumber);

    setState(() {
      _score = 0;
      _scoreKuis = 0;
      _lives = widget.config.initialLives;
      _remainingSeconds = widget.config.durationSeconds;
      _servedCustomers = 0;
      _quizIndex = 0;
      _isPaused = false;
      _isSubmitting = false;
      _isGameEnded = false;
      _selectedToppings.clear();
      _shuffledQuizzes = bank.map((q) => q.shuffled(rng)).toList()..shuffle(rng);
      _startTime = DateTime.now();
    });

    _spawnNextOrder();
    _startTimer();
  }

  void _startTimer() {
    _gameTimer?.cancel();
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isPaused || _isGameEnded) return;
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
        _handleGameOver(isTimeout: true);
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _spawnNextOrder() {
    final customer = _customerManager.spawnCustomer(widget.config.levelNumber);
    setState(() {
      _activeCustomer = customer;
      _currentMenu = SpawnManager.parseMenuFromPesanan(customer.pesanan);
      _requiredToppings = SpawnManager.parseToppingFromPesanan(customer.pesanan);
      _selectedToppings.clear();
    });
  }

  Future<void> _toggleTopping(String topping) async {
    if (_isSubmitting || _isGameEnded) return;
    await AudioService.instance.playClick();
    if (!mounted) return;
    setState(() {
      if (_selectedToppings.contains(topping)) {
        _selectedToppings.remove(topping);
      } else {
        _selectedToppings.add(topping);
      }
    });
  }

  Future<void> _submitOrder() async {
    if (_isSubmitting || _isGameEnded || _activeCustomer == null) return;
    if (_selectedToppings.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal satu topping sebelum menyajikan pesanan.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    await AudioService.instance.playClick();

    await _plateAnimController.forward();
    if (!mounted) return;
    await _plateAnimController.reverse();
    if (!mounted) return;

    final requiredSet = Set<String>.from(_requiredToppings);
    final selectedSet = Set<String>.from(_selectedToppings);
    final isExactMatch =
        requiredSet.length == selectedSet.length &&
        requiredSet.containsAll(selectedSet) &&
        _selectedToppings.length == _requiredToppings.length;

    if (isExactMatch) {
      _customerManager.markCustomerServed();
      setState(() {
        _score += 10;
        _servedCustomers++;
      });

      if (_servedCustomers >= widget.config.targetCustomers) {
        setState(() => _isSubmitting = false);
        await _handleLevelCompleted();
        return;
      }

      if (_servedCustomers % 2 == 0 && _quizIndex < _shuffledQuizzes.length) {
        await _triggerQuiz();
        if (!mounted) return;
      }

      _spawnNextOrder();
    } else {
      await _triggerWrongOrderFeedback();
      if (!mounted) return;

      final nextLives = _lives - 1;
      setState(() => _lives = nextLives);

      if (nextLives <= 0) {
        setState(() => _isSubmitting = false);
        await _handleGameOver(isTimeout: false);
        return;
      }

      await _showFeedbackDialog(
        isSuccess: false,
        title: 'Pesanan Kurang Tepat',
        message: 'Periksa kembali daftar topping yang diminta pelanggan.',
      );
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _triggerWrongOrderFeedback() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final vibrate = prefs.getBool('getar_aktif') ?? true;
      if (vibrate) {
        await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  Future<void> _triggerQuiz() async {
    setState(() => _isPaused = true);
    final question = _shuffledQuizzes[_quizIndex];
    final currentNum = _quizIndex + 1;
    final totalNum = _shuffledQuizzes.length;

    final result = await showQuizPopup(
      context: context,
      question: question,
      currentQuestion: currentNum,
      totalQuestions: totalNum,
    );
    if (!mounted) return;

    setState(() {
      _quizIndex++;
      _isPaused = false;
      if (result == true) {
        _scoreKuis += 5;
      }
    });

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jawaban benar! Bonus +5 poin kuis.'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 2),
        ),
      );
    } else if (result == false) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jawaban belum tepat. Tetap semangat!'),
          backgroundColor: AppColors.accent,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _showFeedbackDialog({
    required bool isSuccess,
    required String title,
    required String message,
  }) async {
    setState(() => _isPaused = true);
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Icon(
          isSuccess ? Icons.check_circle_rounded : Icons.error_rounded,
          color: isSuccess ? AppColors.success : AppColors.accent,
          size: 40,
        ),
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.cardSubtitle(),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    if (mounted) {
      setState(() => _isPaused = false);
    }
  }

  int _elapsedSeconds() {
    if (_startTime == null) return 0;
    return DateTime.now().difference(_startTime!).inSeconds.clamp(
      0,
      widget.config.durationSeconds,
    );
  }

  Future<bool> _persistAndSubmitScores(int elapsed) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final levelNum = widget.config.levelNumber;
      await prefs.setInt('skor_game_level$levelNum', _score);
      await prefs.setInt('skor_kuis_level$levelNum', _scoreKuis);
      await prefs.setInt('waktu_pengerjaan_level$levelNum', elapsed);

      final nama = prefs.getString('nama_siswa') ?? '';
      final kelas = prefs.getString('kelas_siswa') ?? '';
      final tahun = prefs.getString('tahun_ajaran') ?? '2025/2026';
      final semester = prefs.getString('semester') ?? 'Ganjil';

      if (nama.trim().isEmpty || kelas.trim().isEmpty) {
        return false;
      }

      return await LeaderboardService.submitLeaderboard(
        namaSiswa: nama,
        kelas: kelas,
        tahunAjaran: tahun,
        semester: semester,
        skorGameLevel1: levelNum == 1 ? _score : null,
        skorKuisLevel1: levelNum == 1 ? _scoreKuis : null,
        waktuPengerjaanLevel1: levelNum == 1 ? elapsed : null,
        skorGameLevel2: levelNum == 2 ? _score : null,
        skorKuisLevel2: levelNum == 2 ? _scoreKuis : null,
        waktuPengerjaanLevel2: levelNum == 2 ? elapsed : null,
        skorGameLevel3: levelNum == 3 ? _score : null,
        skorKuisLevel3: levelNum == 3 ? _scoreKuis : null,
        waktuPengerjaanLevel3: levelNum == 3 ? elapsed : null,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _handleLevelCompleted() async {
    _gameTimer?.cancel();
    setState(() => _isGameEnded = true);

    final elapsed = _elapsedSeconds();
    await LevelProgress.unlockLevel(widget.config.levelNumber + 1);
    final uploaded = await _persistAndSubmitScores(elapsed);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EndGameDialog(
        isVictory: true,
        levelTitle: widget.config.title,
        gameScore: _score,
        quizScore: _scoreKuis,
        elapsedSeconds: elapsed,
        uploaded: uploaded,
        onReplay: () {
          Navigator.of(ctx).pop();
          _startNewGame();
        },
        onExit: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pop(true);
        },
      ),
    );
  }

  Future<void> _handleGameOver({required bool isTimeout}) async {
    if (_isGameEnded) return;
    _gameTimer?.cancel();
    setState(() => _isGameEnded = true);

    final elapsed = _elapsedSeconds();
    final uploaded = await _persistAndSubmitScores(elapsed);
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EndGameDialog(
        isVictory: false,
        levelTitle: isTimeout ? 'Waktu Habis!' : 'Nyawa Habis!',
        gameScore: _score,
        quizScore: _scoreKuis,
        elapsedSeconds: elapsed,
        uploaded: uploaded,
        onReplay: () {
          Navigator.of(ctx).pop();
          _startNewGame();
        },
        onExit: () {
          Navigator.of(ctx).pop();
          Navigator.of(context).pop(true);
        },
      ),
    );
  }

  Future<void> _confirmExit() async {
    setState(() => _isPaused = true);
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Keluar Permainan?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Progres level yang sedang berjalan tidak akan disimpan.',
          style: AppTextStyles.cardSubtitle(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjut Main'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (shouldExit == true) {
      Navigator.of(context).pop(false);
    } else {
      setState(() => _isPaused = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseAsset = _currentMenu == 'Burger'
        ? 'assets/images/burger_base.png'
        : 'assets/images/pizza_base.png';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _confirmExit();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopHud(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: _buildOrderCard(),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final plateSize = min(
                      constraints.maxWidth * 0.62,
                      constraints.maxHeight * 0.86,
                    ).clamp(130.0, 230.0);

                    return Center(
                      child: ScaleTransition(
                        scale: _plateScaleAnim,
                        child: Container(
                          width: plateSize,
                          height: plateSize,
                          decoration: BoxDecoration(
                            color: AppColors.cornerBlob.withValues(alpha: 0.65),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary,
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x141C1C1E),
                                blurRadius: 18,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Padding(
                                padding: EdgeInsets.all(plateSize * 0.1),
                                child: Image.asset(
                                  baseAsset,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              ..._selectedToppings.map(
                                (topping) => Padding(
                                  padding: EdgeInsets.all(plateSize * 0.18),
                                  child: Image.asset(
                                    'assets/images/topping_$topping.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              _buildBottomToppingSheet(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          _HudIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Keluar',
            onTap: _confirmExit,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _HudBadge(
                    icon: Icons.star_rounded,
                    iconColor: AppColors.primaryDark,
                    label: '${_score + _scoreKuis}',
                  ),
                  const SizedBox(width: 8),
                  _HudBadge(
                    icon: Icons.favorite_rounded,
                    iconColor: AppColors.accent,
                    label: '$_lives',
                  ),
                  const SizedBox(width: 8),
                  _HudBadge(
                    icon: Icons.timer_rounded,
                    iconColor: _remainingSeconds <= 15
                        ? AppColors.accent
                        : AppColors.ink,
                    label: '${_remainingSeconds}s',
                  ),
                  const SizedBox(width: 8),
                  _HudBadge(
                    icon: Icons.people_alt_rounded,
                    iconColor: AppColors.ink,
                    label: '$_servedCustomers/${widget.config.targetCustomers}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          _HudIconButton(
            icon: _isMusicOn
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            tooltip: _isMusicOn ? 'Matikan Musik' : 'Nyalakan Musik',
            onTap: () async {
              final next = !_isMusicOn;
              setState(() => _isMusicOn = next);
              await AudioService.instance.setMusicEnabled(next);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C1C1C1E),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Pesanan $_currentMenu',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.config.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _requiredToppings.map((topping) {
              final isSelected = _selectedToppings.contains(topping);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFEAF7EE)
                      : AppColors.inputFill,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.success : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 14,
                      color: isSelected ? AppColors.success : AppColors.inkMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _toppingLabels[topping] ?? topping,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomToppingSheet() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x141C1C1E),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Pilih Topping (${_selectedToppings.length})',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _selectedToppings.isEmpty || _isSubmitting
                    ? null
                    : () => setState(() => _selectedToppings.clear()),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: SpawnManager.availableToppings.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final topping = SpawnManager.availableToppings[index];
                final selected = _selectedToppings.contains(topping);
                return Material(
                  color: selected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _toggleTopping(topping),
                    child: Container(
                      width: 72,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryDark
                              : AppColors.border,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Image.asset(
                              'assets/images/topping_$topping.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _toppingLabels[topping] ?? topping,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submitOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.restaurant_menu_rounded, size: 20),
              label: Text(
                _isSubmitting ? 'Menyajikan...' : 'Sajikan Pesanan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HudIconButton extends StatelessWidget {
  const _HudIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, color: AppColors.ink, size: 22),
          ),
        ),
      ),
    );
  }
}

class _HudBadge extends StatelessWidget {
  const _HudBadge({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _EndGameDialog extends StatelessWidget {
  const _EndGameDialog({
    required this.isVictory,
    required this.levelTitle,
    required this.gameScore,
    required this.quizScore,
    required this.elapsedSeconds,
    required this.uploaded,
    required this.onReplay,
    required this.onExit,
  });

  final bool isVictory;
  final String levelTitle;
  final int gameScore;
  final int quizScore;
  final int elapsedSeconds;
  final bool uploaded;
  final VoidCallback onReplay;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: isVictory
                    ? AppColors.cornerBlob
                    : const Color(0xFFFDECEC),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isVictory ? Icons.emoji_events_rounded : Icons.replay_rounded,
                size: 34,
                color: isVictory ? AppColors.primaryDark : AppColors.accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isVictory ? 'Level Selesai!' : levelTitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isVictory
                  ? 'Semua pelanggan telah dilayani dengan baik.'
                  : 'Coba lagi untuk meraih skor lebih tinggi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.cardSubtitle(),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _ScoreRow('Skor Game', '$gameScore'),
                  const SizedBox(height: 6),
                  _ScoreRow('Skor Kuis', '$quizScore'),
                  const SizedBox(height: 6),
                  _ScoreRow('Total Skor', '${gameScore + quizScore}'),
                  const SizedBox(height: 6),
                  _ScoreRow('Waktu', '${elapsedSeconds}s'),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              uploaded
                  ? 'Skor berhasil disimpan ke peringkat.'
                  : 'Skor tersimpan lokal (server peringkat tidak terjangkau).',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onExit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: AppColors.ink,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Pilih Level'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onReplay,
                    child: const Text('Main Lagi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.cardSubtitle()),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
