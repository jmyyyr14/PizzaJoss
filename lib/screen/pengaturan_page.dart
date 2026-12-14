import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';
import '../helpers/level_progress.dart';
import '../level/ui_level.dart';
import '../services/audio_service.dart';

class PengaturanPage extends StatefulWidget {
  const PengaturanPage({super.key, this.onSettingsChanged});

  final VoidCallback? onSettingsChanged;

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _musikAktif = true;
  bool _getarAktif = true;
  bool _quotesHarian = true;
  bool _pengingatBelajar = false;
  bool _notificationsReady = false;

  String _namaSiswa = '';
  String _kelasSiswa = '';

  @override
  void initState() {
    super.initState();
    _loadAllSettings();
    _initializeNotifications();
  }

  Future<void> _loadAllSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _musikAktif = prefs.getBool('musik_aktif') ?? true;
      _getarAktif = prefs.getBool('getar_aktif') ?? true;
      _quotesHarian = prefs.getBool('quotes_harian') ?? true;
      _pengingatBelajar = prefs.getBool('pengingat_belajar') ?? false;
      _namaSiswa = prefs.getString('nama_siswa') ?? '';
      _kelasSiswa = prefs.getString('kelas_siswa') ?? '';
    });
  }

  Future<void> _initializeNotifications() async {
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _notificationsPlugin.initialize(initSettings);
      _notificationsReady = true;
    } catch (_) {
      _notificationsReady = false;
    }
  }

  Future<void> _toggleMusik(bool value) async {
    setState(() => _musikAktif = value);
    await AudioService.instance.setMusicEnabled(value);
  }

  Future<void> _toggleGetar(bool value) async {
    setState(() => _getarAktif = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('getar_aktif', value);
  }

  Future<void> _toggleQuotes(bool value) async {
    setState(() => _quotesHarian = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('quotes_harian', value);
    widget.onSettingsChanged?.call();
  }

  Future<void> _toggleReminder(bool value) async {
    if (!_notificationsReady) {
      await _initializeNotifications();
    }

    if (value) {
      final scheduled = await _scheduleDailyReminder();
      if (!mounted) return;
      if (!scheduled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Izin notifikasi belum tersedia di perangkat ini.'),
          ),
        );
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pengingat_belajar', true);
      if (!mounted) return;
      setState(() => _pengingatBelajar = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengingat belajar harian diatur untuk pukul 19:00 WIB.'),
        ),
      );
    } else {
      try {
        await _notificationsPlugin.cancel(0);
      } catch (_) {}
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pengingat_belajar', false);
      if (!mounted) return;
      setState(() => _pengingatBelajar = false);
    }
  }

  Future<bool> _scheduleDailyReminder() async {
    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidPlugin?.requestNotificationsPermission();
      if (granted == false) return false;

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        19,
        0,
      );
      if (scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'pizzajoss_daily_reminder',
          'Pengingat Belajar PizzaJoss',
          channelDescription: 'Pengingat belajar kewirausahaan setiap pukul 19:00 WIB',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );

      await _notificationsPlugin.zonedSchedule(
        0,
        'Waktunya Belajar Wirausaha!',
        'Yuk buka PizzaJoss dan selesaikan tantangan hari ini.',
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _editProfile() async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => const InputNamaKelasDialog(),
    );
    if (updated == true && mounted) {
      await _loadAllSettings();
    }
  }

  Future<void> _confirmDeleteLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Hapus Data Lokal?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: Text(
          'Tindakan ini akan menghapus profil siswa, progres level, dan skor lokal di perangkat ini.',
          style: AppTextStyles.cardSubtitle(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus Data'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await LevelProgress.resetProgress();
    await _loadAllSettings();
    widget.onSettingsChanged?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Seluruh data lokal berhasil dihapus.')),
    );
  }

  void _showLegalModal(String title, String content) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        content: SingleChildScrollView(
          child: Text(content, style: AppTextStyles.cardSubtitle()),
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

  @override
  Widget build(BuildContext context) {
    final profileName =
        _namaSiswa.trim().isEmpty ? 'Belum diatur' : _namaSiswa.trim();
    final profileClass =
        _kelasSiswa.trim().isEmpty ? '-' : 'Kelas ${_kelasSiswa.trim()}';

    return SunnyPageScaffold(
      title: 'PENGATURAN',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _SettingsCard(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.person_rounded, color: AppColors.ink),
                ),
                title: Text(profileName, style: AppTextStyles.cardTitle()),
                subtitle: Text(profileClass, style: AppTextStyles.cardSubtitle()),
                trailing: TextButton(
                  onPressed: _editProfile,
                  child: const Text('Ubah'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'AUDIO & PERMAINAN'),
          const SizedBox(height: 10),
          _SettingsCard(
            children: [
              _SwitchRow(
                icon: Icons.music_note_rounded,
                title: 'Musik Latar',
                subtitle: 'Putar musik saat bermain level',
                value: _musikAktif,
                onChanged: _toggleMusik,
              ),
              const Divider(height: 1, color: AppColors.border),
              _SwitchRow(
                icon: Icons.vibration_rounded,
                title: 'Efek Getar',
                subtitle: 'Getar singkat saat pesanan salah',
                value: _getarAktif,
                onChanged: _toggleGetar,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'BELAJAR & NOTIFIKASI'),
          const SizedBox(height: 10),
          _SettingsCard(
            children: [
              _SwitchRow(
                icon: Icons.lightbulb_outline_rounded,
                title: 'Quotes Harian',
                subtitle: 'Tampilkan motivasi wirausaha di Beranda',
                value: _quotesHarian,
                onChanged: _toggleQuotes,
              ),
              const Divider(height: 1, color: AppColors.border),
              _SwitchRow(
                icon: Icons.notifications_active_outlined,
                title: 'Pengingat Belajar 19:00 WIB',
                subtitle: 'Notifikasi harian agar konsisten belajar',
                value: _pengingatBelajar,
                onChanged: _toggleReminder,
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'TENTANG & PRIVASI'),
          const SizedBox(height: 10),
          _SettingsCard(
            children: [
              _ActionRow(
                icon: Icons.info_outline_rounded,
                title: 'Tentang PizzaJoss v1.0',
                onTap: () => _showLegalModal(
                  'Tentang PizzaJoss',
                  'PizzaJoss adalah aplikasi edukasi kewirausahaan interaktif untuk siswa SMP melalui simulasi kedai pizza, kuis, materi belajar, dan papan peringkat.',
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ActionRow(
                icon: Icons.privacy_tip_outlined,
                title: 'Kebijakan Privasi',
                onTap: () => _showLegalModal(
                  'Kebijakan Privasi',
                  'PizzaJoss hanya menyimpan nama siswa, kelas, tahun ajaran, semester, dan skor permainan untuk keperluan papan peringkat pembelajaran sekolah. Data tidak dibagikan ke pihak ketiga untuk keperluan komersial.',
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ActionRow(
                icon: Icons.description_outlined,
                title: 'Syarat & Ketentuan',
                onTap: () => _showLegalModal(
                  'Syarat & Ketentuan',
                  'Aplikasi ini ditujukan untuk kegiatan belajar mengajar. Gunakan nama dan kelas yang sesuai agar hasil evaluasi di papan peringkat akurat.',
                ),
              ),
              const Divider(height: 1, color: AppColors.border),
              _ActionRow(
                icon: Icons.delete_outline_rounded,
                title: 'Hapus Data Lokal',
                titleColor: AppColors.accent,
                onTap: _confirmDeleteLocalData,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.ink,
      activeTrackColor: AppColors.primary,
      secondary: Icon(icon, color: AppColors.ink),
      title: Text(title, style: AppTextStyles.cardTitle()),
      subtitle: Text(subtitle, style: AppTextStyles.cardSubtitle()),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: titleColor ?? AppColors.ink),
      title: Text(
        title,
        style: AppTextStyles.cardTitle().copyWith(
          color: titleColor ?? AppColors.ink,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.inkMuted,
      ),
      onTap: onTap,
    );
  }
}
