import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioService {
  AudioService._();

  static final AudioService instance = AudioService._();

  static const String _musicPrefKey = 'musik_aktif';

  final AudioPlayer _bgmPlayer = AudioPlayer();
  final AudioPlayer _sfxPlayer = AudioPlayer();

  bool _initialized = false;
  bool _musicEnabled = true;

  bool get isMusicEnabled => _musicEnabled;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _musicEnabled = prefs.getBool(_musicPrefKey) ?? true;
      await _bgmPlayer.setAsset('assets/sound/cute_bgm.mp3');
      await _bgmPlayer.setLoopMode(LoopMode.one);
      await _sfxPlayer.setAsset('assets/sound/button.wav');
    } catch (_) {
      // Ignore audio init errors in headless/test environments.
    }
  }

  Future<void> playBgm() async {
    await init();
    if (!_musicEnabled) return;
    try {
      if (!_bgmPlayer.playing) {
        await _bgmPlayer.play();
      }
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.pause();
    } catch (_) {}
  }

  Future<void> setMusicEnabled(bool enabled) async {
    _musicEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_musicPrefKey, enabled);
    } catch (_) {}

    if (enabled) {
      await playBgm();
    } else {
      await stopBgm();
    }
  }

  Future<void> playClick() async {
    await init();
    try {
      await _sfxPlayer.seek(Duration.zero);
      await _sfxPlayer.play();
    } catch (_) {}
  }
}
