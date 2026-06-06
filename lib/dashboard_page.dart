// ================================================================
//  dashboard_page.dart  —  FIXED VERSION
//  Perbaikan:
//   1. Pull-to-refresh (RefreshIndicator)
//   2. Auto-refresh setelah absen berhasil (onSuccess callback)
//   3. Hapus kolom "Potongan" dari tabel riwayat
//   4. Batasi tabel utama hanya 7 data terbaru
//   5. Tambah tombol "Lihat Selengkapnya" ke halaman riwayat penuh
//   6. Halaman RiwayatAbsensiPage untuk semua data
//   7. FIX: Pindahkan showPentingPopupIfNeeded ke sini agar tidak
//      konflik import antara menu_popups.dart & notifications_page.dart
// ================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';
import 'profile_settings_page.dart';
import 'notifications_page.dart';
import 'menu_popups.dart';
import 'api_service.dart';

// ════════════════════════════════════════════════════════════════════════════
//  showPentingPopupIfNeeded — notifikasi penting saat buka dashboard
//  DIPINDAH KE SINI agar tidak terjadi konflik import:
//  - dashboard_page.dart sudah import notifications_page.dart (ada appNotifications & NotifPriority)
//  - menu_popups.dart tidak perlu tahu soal notifications_page.dart
// ════════════════════════════════════════════════════════════════════════════

void showPentingPopupIfNeeded(BuildContext context) {
  final penting = appNotifications
      .where((n) => n.priority == NotifPriority.penting)
      .toList();
  if (penting.isEmpty) return;

  showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: const BoxDecoration(
                color: Color(0xFFDC2626),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: const [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Notifikasi Penting',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...penting.map(
                    (n) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.title,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            n.body,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0B1F5E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Mengerti',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════

class _C {
  static const bg = Color(0xFFF4F6FA);
  static const surface = Colors.white;
  static const ink = Color(0xFF0F172A);
  static const inkMid = Color(0xFF64748B);
  static const inkLight = Color(0xFFADB5C7);
  static const divider = Color(0xFFEAECF2);
  static const accent = Color(0xFF1D4ED8);
  static const accentSoft = Color(0xFFEFF3FF);
  static const green = Color(0xFF059669);
  static const greenSoft = Color(0xFFECFDF5);
  static const orange = Color(0xFFD97706);
  static const orangeSoft = Color(0xFFFFFBEB);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);

  static const gradStart = Color(0xFF0B1F5E);
  static const gradEnd = Color(0xFF1E56B0);

  static List<BoxShadow> get card => [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.06),
      blurRadius: 12,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> get cardMd => [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.09),
      blurRadius: 18,
      offset: const Offset(0, 4),
    ),
  ];

  static const r6 = BorderRadius.all(Radius.circular(6));
  static const r10 = BorderRadius.all(Radius.circular(10));
  static const r14 = BorderRadius.all(Radius.circular(14));
}

// ════════════════════════════════════════════════════════════════════════════
//  DashboardPage
// ════════════════════════════════════════════════════════════════════════════

class DashboardPage extends StatefulWidget {
  final String username;
  const DashboardPage({super.key, required this.username});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _absensiData = [];

  final _oldPass = TextEditingController();
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();
  bool _h0 = true, _h1 = true, _h2 = true;

  int _statsHadir = 0;
  int _statsTerlambat = 0;
  int _statsAlpha = 0;
  List<Map<String, dynamic>> _pinjamanData = [];
  String _jamMasuk = '–';
  String _jamPulang = '–';

  // Jumlah data yang ditampilkan di tabel utama dashboard
  static const int _previewLimit = 7;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _loadData();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      showPentingPopupIfNeeded(context);
    });
  }

  Future<void> _loadData() async {
    if (!_isLoading) {
      setState(() => _isLoading = true);
    }
    final result = await ApiService.instance.getAbsensiData(widget.username);
    if (!mounted) return;
    if (result != null) {
      final today = result['today'] as Map?;
      setState(() {
        _absensiData = List<Map<String, dynamic>>.from(result['riwayat'] ?? []);
        _statsHadir = (result['stats']?['hadir'] ?? 0) as int;
        _statsTerlambat = (result['stats']?['terlambat'] ?? 0) as int;
        _statsAlpha = (result['stats']?['alpha'] ?? 0) as int;
        _jamMasuk = today?['jam_masuk'] != null
            ? (today!['jam_masuk'] as String).substring(0, 5)
            : '–';
        _jamPulang = today?['jam_pulang'] != null
            ? (today!['jam_pulang'] as String).substring(0, 5)
            : '–';
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }

    final pinjaman = await ApiService.instance.getPinjaman(widget.username);
    if (mounted) setState(() => _pinjamanData = pinjaman);
  }

  // ── Dipanggil setelah absen sukses agar data langsung diperbarui ──────────
  void _onAbsenSuccess() {
    _loadData();
  }

  @override
  void dispose() {
    _oldPass.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      // ── Pull-to-refresh ──────────────────────────────────────────────────
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: _C.accent,
        backgroundColor: Colors.white,
        displacement: 80,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildMenuGrid(),
                  const SizedBox(height: 16),
                  _buildAbsenRow(),
                  const SizedBox(height: 16),
                  _buildStatsRow(),
                  const SizedBox(height: 24),
                  _buildAbsensiTable(),
                  const SizedBox(height: 24),
                  _buildPinjamanTable(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 220,
      backgroundColor: _C.gradStart,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      title: Image.asset(
        'assets/logo.png',
        height: 32,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Center(
            child: Text(
              'LOGO',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
      ),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: const Icon(
                Icons.notifications_outlined,
                color: Colors.white,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsPage()),
                );
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Builder(
                builder: (_) {
                  final count = appNotifications
                      .where((n) => n.priority == NotifPriority.penting)
                      .length;
                  if (count == 0) return const SizedBox.shrink();
                  return Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: Colors.white),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    ProfileSettingsPage(username: widget.username),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_C.gradStart, _C.gradEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),
              Positioned(
                top: 60,
                right: 60,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.04),
                  ),
                ),
              ),
              Positioned(
                bottom: 30,
                left: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.03),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Color(0xFF4ADE80),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              "SIAP ABSEN",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Halo, ${widget.username}.",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          height: 1.2,
                        ),
                      ),
                      const Text(
                        "Siap absen hari ini?",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.15),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _infoChip(Icons.work_outline_rounded, "IT Web"),
                            _infoChipDivider(),
                            _infoChip(Icons.schedule_rounded, "08:00 – 17:00"),
                            _infoChipDivider(),
                            _infoChip(Icons.location_on_outlined, "GPS aktif"),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: Colors.white60),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );

  Widget _infoChipDivider() => Container(
    width: 1,
    height: 12,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: Colors.white.withOpacity(0.25),
  );

  Widget _buildMenuGrid() {
    final items = [
      _Menu(
        'Absen',
        'Tap untuk pilih absen masuk atau pulang.',
        Icons.fingerprint_rounded,
        _C.accent,
        false,
      ),
      _Menu(
        'Pengajuan Izin',
        'Ajukan izin untuk keperluan tertentu.',
        Icons.event_available_rounded,
        const Color(0xFF7C3AED),
        false,
      ),
      _Menu(
        'Absen Darurat',
        'Absen di luar radius kantor. Wajib isi keterangan.',
        Icons.warning_amber_rounded,
        const Color(0xFFDC2626),
        false,
      ),
      _Menu(
        'Pengajuan Pinjaman',
        'Ajukan pinjaman dengan nominal, tenor, dan alasan.',
        Icons.account_balance_wallet_outlined,
        const Color(0xFFB45309),
        false,
      ),
      _Menu(
        'Pengajuan Cuti',
        'Ajukan cuti jika kamu akan libur kerja.',
        Icons.beach_access_outlined,
        _C.inkLight,
        true,
      ),
      _Menu(
        'Tukar Libur',
        'Ajukan tukar hari libur 1x. Butuh persetujuan admin.',
        Icons.compare_arrows_rounded,
        const Color(0xFF0891B2),
        false,
      ),
      _Menu(
        'Data NOC',
        'Input tanggal, jam, perubahan, dan foto untuk NOC.',
        Icons.router_outlined,
        const Color(0xFF059669),
        false,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: _C.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "Menu Utama",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _C.ink,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(flex: 1, child: _menuCard(items[0])),
            const SizedBox(width: 10),
            Expanded(flex: 1, child: _menuCard(items[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _menuCard(items[2])),
            const SizedBox(width: 10),
            Expanded(child: _menuCard(items[3])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _menuCard(items[4])),
            const SizedBox(width: 10),
            Expanded(child: _menuCard(items[5])),
            const SizedBox(width: 10),
            Expanded(child: _menuCard(items[6])),
          ],
        ),
      ],
    );
  }

  Widget _menuCard(_Menu m) {
    void handleTap() {
      switch (m.title) {
        case 'Absen':
          // ── FIX: pass onSuccess callback agar data langsung update ──
          showAbsenPopup(context, onSuccess: _onAbsenSuccess);
          break;
        case 'Pengajuan Izin':
          showIzinPopup(context);
          break;
        case 'Absen Darurat':
          // ── FIX: pass onSuccess callback ──
          showAbsenDaruratPopup(context, onSuccess: _onAbsenSuccess);
          break;
        case 'Pengajuan Pinjaman':
          showPinjamanPopup(context);
          break;
        case 'Tukar Libur':
          showTukarLiburPopup(context);
          break;
        case 'Data NOC':
          showDataNocPopup(context);
          break;
        default:
          break;
      }
    }

    return GestureDetector(
      onTap: m.soon ? null : handleTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: m.soon ? const Color(0xFFF8F8F8) : _C.surface,
          borderRadius: _C.r10,
          border: Border.all(color: m.soon ? _C.divider : _C.divider),
          boxShadow: m.soon ? null : _C.card,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: m.soon ? _C.bg : m.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    m.icon,
                    size: 18,
                    color: m.soon ? _C.inkLight : m.color,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  m.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.soon ? _C.inkLight : _C.ink,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  m.desc,
                  style: const TextStyle(
                    fontSize: 11,
                    color: _C.inkMid,
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            if (m.soon)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _C.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    "SOON",
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: _C.inkLight,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAbsenRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: _C.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "Absensi Hari Ini",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _C.ink,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _infoTile(
                label: "JAM MASUK / PULANG",
                child: Text(
                  "$_jamMasuk / $_jamPulang",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _C.ink,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: _infoTile(
                label: "TARGET JAM PULANG",
                accent: true,
                child: const Text(
                  "17:00 WIB",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _C.accent,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _infoTile({
    required String label,
    required Widget child,
    bool accent = false,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: accent ? _C.accentSoft : _C.surface,
        borderRadius: _C.r10,
        border: Border.all(
          color: accent ? _C.accent.withOpacity(0.2) : _C.divider,
        ),
        boxShadow: accent ? null : _C.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _C.inkLight,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: _C.accent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "Statistik Bulan Ini",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _C.ink,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _statTile(
              "HADIR\nBULAN INI",
              "$_statsHadir Hari",
              _C.green,
              Icons.check_circle_outline_rounded,
            ),
            const SizedBox(width: 10),
            _statTile(
              "TERLAMBAT",
              "$_statsTerlambat Hari",
              _C.orange,
              Icons.timer_off_outlined,
            ),
            const SizedBox(width: 10),
            _statTile(
              "IZIN/CUTI",
              "$_statsAlpha Hari",
              _C.inkLight,
              Icons.event_busy_outlined,
            ),
          ],
        ),
      ],
    );
  }

  Widget _statTile(String label, String val, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: _C.r10,
          border: Border.all(color: _C.divider),
          boxShadow: _C.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(icon, size: 15, color: color),
            ),
            const SizedBox(height: 10),
            Text(
              val,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: _C.inkLight,
                letterSpacing: 0.3,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Kolom tabel (TANPA kolom Potongan) ──────────────────────────────────
  static const _colTgl = 130.0;
  static const _colMasuk = 64.0;
  static const _colPulang = 64.0;
  static const _colStatus = 100.0;
  static const _colCatatan = 160.0;
  static const _tableHPad = 18.0;

  double get _tableMinWidth =>
      _colTgl +
      _colMasuk +
      _colPulang +
      _colStatus +
      _colCatatan +
      _tableHPad * 2;

  Widget _buildAbsensiTable() {
    // Ambil hanya _previewLimit data terbaru untuk tampilan utama
    final previewData = _absensiData.take(_previewLimit).toList();
    final hasMore = _absensiData.length > _previewLimit;

    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: _C.r14,
        boxShadow: _C.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header tabel ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: _C.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "Riwayat Absensi Terbaru",
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _C.ink,
                    ),
                  ),
                ),
                // Badge jumlah total data
                if (!_isLoading && _absensiData.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _C.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_absensiData.length} data',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _C.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: _C.divider),

          if (_isLoading)
            _skeleton()
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: _tableHPad),
              child: SizedBox(
                width: _tableMinWidth - _tableHPad * 2,
                child: Column(
                  children: [
                    // ── Header kolom ─────────────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          SizedBox(width: _colTgl, child: const _TH("TANGGAL")),
                          SizedBox(width: _colMasuk, child: const _TH("MASUK")),
                          SizedBox(
                            width: _colPulang,
                            child: const _TH("PULANG"),
                          ),
                          SizedBox(
                            width: _colStatus,
                            child: const _TH("STATUS"),
                          ),
                          SizedBox(
                            width: _colCatatan,
                            child: const _TH("CATATAN"),
                          ),
                          // ── KOLOM POTONGAN DIHAPUS ──
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: _C.divider),

                    // ── Baris data (max _previewLimit) ────────────────────
                    if (previewData.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            "Belum ada data absensi",
                            style: TextStyle(
                              fontSize: 13,
                              color: _C.inkLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      )
                    else
                      ...List.generate(previewData.length, (i) {
                        final d = previewData[i];

                        final st = (d['status'] as String?) ?? '-';
                        final isDarurat =
                            d['is_darurat'] == true || d['is_darurat'] == 1;
                        final stDarurat =
                            (d['status_darurat'] as String?) ?? '';
                        final catatanAdmin =
                            (d['catatan_admin'] as String?) ?? '';

                        Color stColor;
                        Color stBg;

                        if (isDarurat) {
                          if (stDarurat == 'Disetujui') {
                            stColor = const Color(0xFF059669);
                            stBg = const Color(0xFFECFDF5);
                          } else if (stDarurat == 'Ditolak') {
                            stColor = const Color(0xFFDC2626);
                            stBg = const Color(0xFFFEF2F2);
                          } else {
                            stColor = const Color(0xFFD97706);
                            stBg = const Color(0xFFFFFBEB);
                          }
                        } else {
                          final isLate = st == 'Terlambat';
                          final isAlpha = st == 'Alpha' || st == 'Tidak Hadir';
                          stColor = isLate
                              ? _C.orange
                              : isAlpha
                              ? _C.red
                              : _C.green;
                          stBg = isLate
                              ? _C.orangeSoft
                              : isAlpha
                              ? _C.redSoft
                              : _C.greenSoft;
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: _colTgl,
                                    child: Text(
                                      (d['tgl'] as String?) ?? '-',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _C.ink,
                                        fontWeight: FontWeight.w500,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: _colMasuk,
                                    child: Text(
                                      (d['masuk'] as String?) ?? '-',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _C.inkMid,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: _colPulang,
                                    child: Text(
                                      (d['pulang'] as String?) ?? '-',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: _C.inkMid,
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: _colStatus,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: stBg,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            st.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w700,
                                              color: stColor,
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                        ),
                                        if (isDarurat) ...[
                                          const SizedBox(height: 3),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: stBg,
                                              borderRadius:
                                                  BorderRadius.circular(3),
                                              border: Border.all(
                                                color: stColor.withOpacity(0.3),
                                              ),
                                            ),
                                            child: Text(
                                              stDarurat == 'Disetujui'
                                                  ? '✓ Terverifikasi'
                                                  : stDarurat == 'Ditolak'
                                                  ? '✗ Ditolak'
                                                  : '⏳ Menunggu',
                                              style: TextStyle(
                                                fontSize: 8,
                                                fontWeight: FontWeight.w700,
                                                color: stColor,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Absen Darurat',
                                            style: TextStyle(
                                              fontSize: 9,
                                              color: Color(0xFFDC2626),
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: _colCatatan,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (d['catatan'] as String?) ?? '-',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: _C.inkMid,
                                          ),
                                        ),
                                        if (isDarurat &&
                                            stDarurat == 'Ditolak' &&
                                            catatanAdmin.isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Admin: $catatanAdmin',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Color(0xFFDC2626),
                                              fontStyle: FontStyle.italic,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  // ── KOLOM POTONGAN DIHAPUS ──
                                ],
                              ),
                            ),
                            if (i < previewData.length - 1)
                              const Divider(height: 1, color: _C.divider),
                          ],
                        );
                      }),
                  ],
                ),
              ),
            ),

          // ── Hint geser ────────────────────────────────────────────────────
          if (!_isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 14, bottom: 4, top: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Icon(Icons.swipe_rounded, size: 13, color: _C.inkLight),
                  SizedBox(width: 4),
                  Text(
                    "Geser untuk lihat lebih",
                    style: TextStyle(
                      fontSize: 10.5,
                      color: _C.inkLight,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),

          // ── Tombol Lihat Selengkapnya ─────────────────────────────────────
          if (!_isLoading && hasMore) ...[
            const Divider(height: 1, color: _C.divider),
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RiwayatAbsensiPage(
                      username: widget.username,
                      allData: _absensiData,
                    ),
                  ),
                );
              },
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(14),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Lihat Selengkapnya",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _C.accent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: _C.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "(${_absensiData.length - _previewLimit} data lainnya)",
                      style: const TextStyle(fontSize: 11, color: _C.inkLight),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (!_isLoading && !hasMore && _absensiData.isNotEmpty)
            const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _skeleton() => Shimmer.fromColors(
    baseColor: const Color(0xFFEEEFF2),
    highlightColor: _C.bg,
    child: Container(
      height: 180,
      margin: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
      ),
    ),
  );

  Widget _buildPinjamanTable() {
    return Container(
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: _C.r14,
        boxShadow: _C.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 16,
                  decoration: BoxDecoration(
                    color: _C.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  "Riwayat Pinjaman",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _C.ink,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _C.divider),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: const [
                Expanded(flex: 2, child: _TH("TANGGAL")),
                Expanded(flex: 2, child: _TH("NOMINAL")),
                Expanded(flex: 1, child: _TH("TENOR")),
                Expanded(flex: 2, child: _TH("CICILAN/BULAN")),
                Expanded(flex: 1, child: _TH("STATUS")),
              ],
            ),
          ),
          const Divider(height: 1, color: _C.divider),
          if (_isLoading)
            _skeleton()
          else if (_pinjamanData.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  "Belum ada riwayat pinjaman",
                  style: TextStyle(
                    fontSize: 13,
                    color: _C.inkLight,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            ...List.generate(_pinjamanData.length, (i) {
              final d = _pinjamanData[i];
              final status = (d['status'] as String?) ?? '-';
              final isApproved = status.toLowerCase() == 'disetujui';
              final isPending = status.toLowerCase() == 'menunggu';
              final stColor = isApproved
                  ? _C.green
                  : isPending
                  ? _C.orange
                  : _C.red;
              final stBg = isApproved
                  ? _C.greenSoft
                  : isPending
                  ? _C.orangeSoft
                  : _C.redSoft;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            (d['tanggal'] as String?) ?? '-',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _C.ink,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            (d['nominal'] as String?) ?? '-',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _C.inkMid,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            d['tenor'] != null ? '${d['tenor']} bln' : '-',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _C.inkMid,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            (d['cicilan'] as String?) ?? '-',
                            style: const TextStyle(
                              fontSize: 12,
                              color: _C.inkMid,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: stBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: stColor,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (i < _pinjamanData.length - 1)
                    const Divider(height: 1, color: _C.divider),
                ],
              );
            }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
//  RiwayatAbsensiPage — halaman penuh semua riwayat absensi
// ════════════════════════════════════════════════════════════════════════════

class RiwayatAbsensiPage extends StatefulWidget {
  final String username;
  final List<Map<String, dynamic>> allData;

  const RiwayatAbsensiPage({
    super.key,
    required this.username,
    required this.allData,
  });

  @override
  State<RiwayatAbsensiPage> createState() => _RiwayatAbsensiPageState();
}

class _RiwayatAbsensiPageState extends State<RiwayatAbsensiPage> {
  late List<Map<String, dynamic>> _data;
  bool _isLoading = false;

  static const _colTgl = 130.0;
  static const _colMasuk = 64.0;
  static const _colPulang = 64.0;
  static const _colStatus = 100.0;
  static const _colCatatan = 160.0;
  static const _tableHPad = 18.0;

  double get _tableMinWidth =>
      _colTgl +
      _colMasuk +
      _colPulang +
      _colStatus +
      _colCatatan +
      _tableHPad * 2;

  @override
  void initState() {
    super.initState();
    _data = widget.allData;
  }

  Future<void> _refresh() async {
    setState(() => _isLoading = true);
    final result = await ApiService.instance.getAbsensiData(widget.username);
    if (mounted && result != null) {
      setState(() {
        _data = List<Map<String, dynamic>>.from(result['riwayat'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: _C.gradStart,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat Absensi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              widget.username,
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _refresh,
            tooltip: 'Refresh',
          ),
        ],
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: _C.accent,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _data.isEmpty
            ? const Center(
                child: Text(
                  'Belum ada data absensi',
                  style: TextStyle(color: _C.inkLight, fontSize: 14),
                ),
              )
            : Column(
                children: [
                  // Info strip
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: _C.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _C.accent.withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.history_rounded,
                          size: 16,
                          color: _C.accent,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Total ${_data.length} data absensi',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _C.accent,
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'Tarik ke bawah untuk refresh',
                          style: TextStyle(
                            fontSize: 10,
                            color: _C.inkLight,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Tabel scrollable horizontal
                  Expanded(
                    child: SingleChildScrollView(
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        decoration: BoxDecoration(
                          color: _C.surface,
                          borderRadius: _C.r14,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withOpacity(0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: _tableHPad,
                          ),
                          child: SizedBox(
                            width: _tableMinWidth - _tableHPad * 2,
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: _colTgl,
                                        child: const _TH("TANGGAL"),
                                      ),
                                      SizedBox(
                                        width: _colMasuk,
                                        child: const _TH("MASUK"),
                                      ),
                                      SizedBox(
                                        width: _colPulang,
                                        child: const _TH("PULANG"),
                                      ),
                                      SizedBox(
                                        width: _colStatus,
                                        child: const _TH("STATUS"),
                                      ),
                                      SizedBox(
                                        width: _colCatatan,
                                        child: const _TH("CATATAN"),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1, color: _C.divider),
                                ..._buildRows(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  List<Widget> _buildRows() {
    return List.generate(_data.length, (i) {
      final d = _data[i];
      final st = (d['status'] as String?) ?? '-';
      final isDarurat = d['is_darurat'] == true || d['is_darurat'] == 1;
      final stDarurat = (d['status_darurat'] as String?) ?? '';
      final catatanAdmin = (d['catatan_admin'] as String?) ?? '';

      Color stColor;
      Color stBg;

      if (isDarurat) {
        if (stDarurat == 'Disetujui') {
          stColor = const Color(0xFF059669);
          stBg = const Color(0xFFECFDF5);
        } else if (stDarurat == 'Ditolak') {
          stColor = const Color(0xFFDC2626);
          stBg = const Color(0xFFFEF2F2);
        } else {
          stColor = const Color(0xFFD97706);
          stBg = const Color(0xFFFFFBEB);
        }
      } else {
        final isLate = st == 'Terlambat';
        final isAlpha = st == 'Alpha' || st == 'Tidak Hadir';
        stColor = isLate
            ? _C.orange
            : isAlpha
            ? _C.red
            : _C.green;
        stBg = isLate
            ? _C.orangeSoft
            : isAlpha
            ? _C.redSoft
            : _C.greenSoft;
      }

      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: _colTgl,
                  child: Text(
                    (d['tgl'] as String?) ?? '-',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _C.ink,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
                SizedBox(
                  width: _colMasuk,
                  child: Text(
                    (d['masuk'] as String?) ?? '-',
                    style: const TextStyle(fontSize: 12, color: _C.inkMid),
                  ),
                ),
                SizedBox(
                  width: _colPulang,
                  child: Text(
                    (d['pulang'] as String?) ?? '-',
                    style: const TextStyle(fontSize: 12, color: _C.inkMid),
                  ),
                ),
                SizedBox(
                  width: _colStatus,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: stBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          st.toUpperCase(),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: stColor,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      if (isDarurat) ...[
                        const SizedBox(height: 3),
                        Text(
                          stDarurat == 'Disetujui'
                              ? '✓ Terverifikasi'
                              : stDarurat == 'Ditolak'
                              ? '✗ Ditolak'
                              : '⏳ Menunggu',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: stColor,
                          ),
                        ),
                        const Text(
                          'Absen Darurat',
                          style: TextStyle(
                            fontSize: 9,
                            color: Color(0xFFDC2626),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(
                  width: _colCatatan,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (d['catatan'] as String?) ?? '-',
                        style: const TextStyle(fontSize: 11, color: _C.inkMid),
                      ),
                      if (isDarurat &&
                          stDarurat == 'Ditolak' &&
                          catatanAdmin.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Admin: $catatanAdmin',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFFDC2626),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i < _data.length - 1) const Divider(height: 1, color: _C.divider),
        ],
      );
    });
  }
}

// ── Widget helpers ──────────────────────────────────────────────────────────

class _TH extends StatelessWidget {
  final String text;
  const _TH(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 9.5,
      fontWeight: FontWeight.w700,
      color: _C.inkLight,
      letterSpacing: 0.8,
    ),
  );
}

class _Menu {
  final String title, desc;
  final IconData icon;
  final Color color;
  final bool soon;
  const _Menu(this.title, this.desc, this.icon, this.color, this.soon);
}
