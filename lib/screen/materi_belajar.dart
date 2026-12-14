import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_chrome.dart';
import '../services/materi_service.dart';

class MateriBelajar extends StatefulWidget {
  const MateriBelajar({super.key});

  @override
  State<MateriBelajar> createState() => _MateriBelajarState();
}

class _MateriBelajarState extends State<MateriBelajar> {
  static const List<String> _tabs = ['Kelas 7', 'Kelas 8', 'Kelas 9'];

  int _selectedTab = 0;
  bool _isLoading = true;
  String? _errorMessage;
  List<MateriItem> _allMateri = [];

  @override
  void initState() {
    super.initState();
    _loadMateri();
  }

  Future<void> _loadMateri() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await MateriService.fetchMateri();
      if (!mounted) return;
      setState(() {
        _allMateri = items;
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

  Future<void> _openMateriUrl(String url) async {
    if (!MateriService.isSafeWebUrl(url)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan materi tidak valid.')),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        Uri.parse(url.trim()),
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka tautan materi.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka file materi.')),
      );
    }
  }

  List<MateriItem> get _filteredMateri {
    final targetClass = '${7 + _selectedTab}';
    return _allMateri.where((m) => m.kelas == targetClass).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredMateri;

    return SunnyPageScaffold(
      title: 'MATERI BELAJAR',
      trailing: IconButton(
        tooltip: 'Muat ulang materi',
        onPressed: _isLoading ? null : _loadMateri,
        icon: const Icon(Icons.refresh_rounded, color: AppColors.ink),
      ),
      body: Column(
        children: [
          CategoryTabBar(
            tabs: _tabs,
            selectedIndex: _selectedTab,
            onSelected: (index) => setState(() => _selectedTab = index),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.ink,
              backgroundColor: AppColors.primary,
              onRefresh: _loadMateri,
              child: _buildBody(items),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(List<MateriItem> items) {
    if (_isLoading) {
      return StatePlaceholderView.loadingSkeleton();
    }

    if (_errorMessage != null) {
      return StatePlaceholderView.error(
        title: 'Gagal Memuat Materi',
        message: _errorMessage!,
        onRetry: _loadMateri,
      );
    }

    if (items.isEmpty) {
      return StatePlaceholderView.empty(
        icon: Icons.menu_book_outlined,
        title: 'Belum Ada Materi',
        message: 'Materi untuk ${_tabs[_selectedTab]} belum tersedia saat ini.',
        actionLabel: 'Muat Ulang',
        onAction: _loadMateri,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return HorizontalContentCard(
          leading: Container(
            color: AppColors.cornerBlob,
            child: const Center(
              child: Icon(
                Icons.picture_as_pdf_rounded,
                color: AppColors.accent,
                size: 34,
              ),
            ),
          ),
          title: item.judul,
          subtitle: item.deskripsi,
          highlightText: 'Kelas ${item.kelas}',
          ctaLabel: 'Baca',
          onCtaTap: () => _openMateriUrl(item.fileUrl),
        );
      },
    );
  }
}
