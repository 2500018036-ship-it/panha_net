// ================================================================
//  menu_popups.dart  —  FIXED VERSION
//  Perbaikan:
//   1. FIX: Popup Absen Darurat overflow (BOTTOM OVERFLOWED BY 276 PIXELS)
//      → Dibungkus ConstrainedBox + maxHeight agar tidak melebihi layar
//   2. FIX: onSuccess callback pada showAbsenPopup & showAbsenDaruratPopup
//      agar dashboard auto-refresh setelah absen berhasil
//   3. FIX: Hapus showPentingPopupIfNeeded dari file ini
//      → Dipindah ke dashboard_page.dart agar tidak konflik import
//      (appNotifications & NotifPriority hanya ada di notifications_page.dart
//       yang tidak diimport di sini)
// ================================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'api_service.dart';

class _PC {
  static const bg = Color(0xFFF4F6FA);
  static const surface = Colors.white;
  static const ink = Color(0xFF0F172A);
  static const inkMid = Color(0xFF64748B);
  static const inkLight = Color(0xFFADB5C7);
  static const divider = Color(0xFFEAECF2);
  static const accent = Color(0xFF1D4ED8);
  static const accentSoft = Color(0xFFEFF3FF);
  static const green = Color(0xFF059669);
  static const orange = Color(0xFFD97706);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);
}

// ════════════════════════════════════════════════════════════════════════════
//  _PopupShell — Container utama semua popup
//  FIX: maxHeight agar popup tidak melebihi layar saat keyboard muncul
// ════════════════════════════════════════════════════════════════════════════

class _PopupShell extends StatefulWidget {
  final String title;
  final Color headerColor;
  final IconData headerIcon;
  final Widget body;

  const _PopupShell({
    required this.title,
    required this.headerColor,
    required this.headerIcon,
    required this.body,
  });

  @override
  State<_PopupShell> createState() => _PopupShellState();
}

class _PopupShellState extends State<_PopupShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    await _ctrl.reverse(from: 1.0);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // ── FIX: hitung tinggi maksimum popup agar tidak overflow ──────────────
    final screenHeight = MediaQuery.of(context).size.height;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight =
        screenHeight - keyboardHeight - 60; // 60 = margin atas bawah

    return FadeTransition(
      opacity: _fade,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
        child: ScaleTransition(
          scale: _scale,
          child: ConstrainedBox(
            // ── FIX UTAMA: batasi tinggi maksimum dialog ──────────────────
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Container(
              decoration: BoxDecoration(
                color: _PC.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 36,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Header ──────────────────────────────────────────────
                    Container(
                      width: double.infinity,
                      color: widget.headerColor,
                      padding: const EdgeInsets.fromLTRB(18, 13, 10, 13),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              widget.headerIcon,
                              size: 17,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              widget.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Material(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: _close,
                              child: const Padding(
                                padding: EdgeInsets.all(6),
                                child: Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),

                    // ── Body: Expanded + scrollable ─────────────────────────
                    Flexible(child: widget.body),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _label(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(
    t,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: _PC.inkLight,
      letterSpacing: 0.9,
    ),
  ),
);

InputDecoration _dec(String hint, {IconData? icon}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(fontSize: 13.5, color: _PC.inkLight),
  prefixIcon: icon != null ? Icon(icon, size: 17, color: _PC.inkLight) : null,
  filled: true,
  fillColor: _PC.bg,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide.none,
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: _PC.divider),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: const BorderSide(color: Color(0xFF0B1F5E), width: 1.5),
  ),
);

Widget _btn({
  required String label,
  required VoidCallback onPressed,
  Color color = const Color(0xFF0B1F5E),
  IconData icon = Icons.send_rounded,
}) => SizedBox(
  width: double.infinity,
  child: ElevatedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 16),
    label: Text(
      label,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    style: ElevatedButton.styleFrom(
      backgroundColor: color,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
);

void _toast(BuildContext ctx, String msg, {bool err = false}) {
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(
            err
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(msg, style: const TextStyle(fontSize: 13))),
        ],
      ),
      backgroundColor: err ? _PC.red : _PC.green,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
      elevation: 0,
      duration: const Duration(seconds: 3),
    ),
  );
}

Widget _infoCard({required String label, required Widget child}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
  decoration: BoxDecoration(
    color: _PC.bg,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: _PC.divider),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: _PC.inkLight,
          letterSpacing: 0.9,
        ),
      ),
      const SizedBox(height: 4),
      child,
    ],
  ),
);

Widget _dateTile(
  String label,
  VoidCallback onTap, {
  bool active = false,
  Color color = const Color(0xFF0B1F5E),
}) => GestureDetector(
  onTap: onTap,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: _PC.bg,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(
        color: active ? color.withOpacity(0.5) : _PC.divider,
        width: active ? 1.5 : 1,
      ),
    ),
    child: Row(
      children: [
        const Icon(
          Icons.calendar_today_outlined,
          size: 15,
          color: _PC.inkLight,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              color: active ? _PC.ink : _PC.inkLight,
            ),
          ),
        ),
      ],
    ),
  ),
);

Widget _fileRow({
  required String? fileName,
  required VoidCallback onTap,
  Color activeColor = const Color(0xFF0B1F5E),
}) => GestureDetector(
  onTap: onTap,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(
      color: _PC.bg,
      borderRadius: BorderRadius.circular(11),
      border: Border.all(
        color: fileName != null ? activeColor.withOpacity(0.4) : _PC.divider,
        width: fileName != null ? 1.5 : 1,
      ),
    ),
    child: Row(
      children: [
        Icon(
          fileName != null
              ? Icons.attach_file_rounded
              : Icons.upload_file_outlined,
          size: 17,
          color: fileName != null ? activeColor : _PC.inkLight,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            fileName ?? 'Pilih file...',
            style: TextStyle(
              fontSize: 13.5,
              color: fileName != null ? _PC.ink : _PC.inkLight,
            ),
          ),
        ),
        if (fileName != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: activeColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Terpilih',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: activeColor,
              ),
            ),
          ),
      ],
    ),
  ),
);

// ════════════════════════════════════════════════════════════════════════════
//  showAbsenPopup — FIX: tambah parameter onSuccess
// ════════════════════════════════════════════════════════════════════════════

void showAbsenPopup(BuildContext context, {VoidCallback? onSuccess}) =>
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => _AbsenPopup(onSuccess: onSuccess),
    );

class _AbsenPopup extends StatefulWidget {
  final VoidCallback? onSuccess;
  const _AbsenPopup({this.onSuccess});
  @override
  State<_AbsenPopup> createState() => _AbsenPopupState();
}

class _AbsenPopupState extends State<_AbsenPopup> {
  String? _jenis;
  String _gps = 'Meminta lokasi...';
  bool _gpsOk = false;
  File? _photo;
  bool _busy = false;

  Position? _position;

  late Timer _timer;
  late String _time;
  late String _date;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _fetchGps();
  }

  void _tick() {
    final n = DateTime.now();
    const d = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    if (!mounted) return;
    setState(() {
      _time =
          '${n.hour.toString().padLeft(2, '0')}.${n.minute.toString().padLeft(2, '0')}.${n.second.toString().padLeft(2, '0')}';
      _date = '${d[n.weekday - 1]}, ${n.day} ${m[n.month - 1]} ${n.year}';
    });
  }

  Future<void> _fetchGps() async {
    setState(() {
      _gps = 'Mengambil lokasi GPS...';
      _gpsOk = false;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _gps = 'Layanan GPS tidak aktif');
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _gps = 'Izin lokasi ditolak');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (!mounted) return;
      setState(() {
        _position = pos;
        _gps =
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (±${pos.accuracy.toStringAsFixed(0)}m)';
        _gpsOk = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _gps = 'Gagal: $e');
    }
  }

  Future<void> _takeSelfie() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 70,
        maxWidth: 1024,
      );
      if (picked != null && mounted) {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'selfie_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedFile = await File(
          picked.path,
        ).copy(p.join(appDir.path, fileName));
        setState(() => _photo = savedFile);
      }
    } catch (e) {
      _toast(context, 'Tidak dapat membuka kamera: $e', err: true);
    }
  }

  void _submit() async {
    if (_jenis == null) {
      _toast(context, 'Pilih jenis absensi', err: true);
      return;
    }
    if (_photo == null) {
      _toast(context, 'Ambil foto selfie terlebih dahulu', err: true);
      return;
    }
    if (_position == null) {
      _toast(
        context,
        'GPS belum tersedia. Tunggu atau tap Refresh GPS.',
        err: true,
      );
      return;
    }
    setState(() => _busy = true);

    final result = _jenis == 'Masuk'
        ? await ApiService.instance.absenMasuk(
            photoFile: _photo!,
            latitude: _position!.latitude,
            longitude: _position!.longitude,
          )
        : await ApiService.instance.absenPulang(
            photoFile: _photo!,
            latitude: _position!.latitude,
            longitude: _position!.longitude,
          );

    if (!mounted) return;
    Navigator.of(context).pop();

    // ── FIX: panggil onSuccess agar dashboard auto-refresh ────────────────
    if (result['success'] == true) {
      widget.onSuccess?.call();
    }

    _toast(
      context,
      result['success']
          ? 'Absensi $_jenis berhasil! ${result['data']?['catatan'] ?? ''}'
          : result['message'],
      err: !result['success'],
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _PopupShell(
      title: 'Proses Absensi',
      headerColor: const Color(0xFF0B1F5E),
      headerIcon: Icons.fingerprint_rounded,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('JENIS ABSENSI (WAJIB PILIH)'),
            DropdownButtonFormField<String>(
              value: _jenis,
              hint: const Text(
                'Pilih jenis absensi',
                style: TextStyle(fontSize: 13.5, color: _PC.inkLight),
              ),
              decoration: _dec(''),
              style: const TextStyle(fontSize: 13.5, color: _PC.ink),
              items: const [
                DropdownMenuItem(value: 'Masuk', child: Text('Absen Masuk')),
                DropdownMenuItem(value: 'Pulang', child: Text('Absen Pulang')),
              ],
              onChanged: (v) => setState(() => _jenis = v),
            ),
            const SizedBox(height: 14),

            _label('FOTO SELFIE'),
            GestureDetector(
              onTap: _busy ? null : _takeSelfie,
              child: Container(
                width: double.infinity,
                height: 110,
                decoration: BoxDecoration(
                  color: _photo != null
                      ? Colors.transparent
                      : const Color(0xFF0D1117),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _photo != null
                        ? _PC.green.withOpacity(0.5)
                        : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: _photo != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(_photo!, fit: BoxFit.cover),
                            Positioned(
                              bottom: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.refresh_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Ulangi',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: _PC.green,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.camera_alt_outlined,
                            size: 28,
                            color: Colors.white30,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tap untuk ambil foto selfie',
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 12.5,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Gunakan kamera depan',
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 14),

            _label('INFORMASI ABSENSI'),
            Row(
              children: [
                Expanded(
                  child: _infoCard(
                    label: 'GPS',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _gpsOk
                                  ? Icons.location_on_rounded
                                  : Icons.location_searching_rounded,
                              size: 13,
                              color: _gpsOk ? _PC.green : _PC.orange,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                _gps,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _gpsOk ? _PC.green : _PC.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!_gpsOk)
                          GestureDetector(
                            onTap: _fetchGps,
                            child: const Padding(
                              padding: EdgeInsets.only(top: 4),
                              child: Text(
                                'Refresh GPS',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: _PC.accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _infoCard(
                    label: 'WAKTU',
                    child: Text(
                      '$_date\npukul $_time',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _PC.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            _infoCard(
              label: 'SHIFT',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Shift Pagi – Sore (08:00 – 17:00)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: _PC.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _bul('Tidak telat: absen masuk 07:30 – 08:00 WIB.'),
                  _bul('Mulai telat pada pukul 08:01 – 17:00 WIB.'),
                  _bul('Agar tidak telat: lakukan absen sebelum 08:01 WIB.'),
                ],
              ),
            ),
            const SizedBox(height: 8),

            _infoCard(
              label: 'ATURAN WAKTU',
              child: const Text(
                'Masuk: 07:30 – 17:00 WIB  |  Tidak telat s/d 08:00 WIB  |  Pulang: maks 23:00 WIB (wajib sudah absen masuk)',
                style: TextStyle(
                  fontSize: 11.5,
                  color: _PC.inkMid,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 20),

            _btn(
              label: _busy ? 'Memproses...' : 'Kirim Absensi',
              icon: Icons.fingerprint_rounded,
              onPressed: _busy ? () {} : _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bul(String t) => Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• ', style: TextStyle(fontSize: 11, color: _PC.inkMid)),
        Expanded(
          child: Text(
            t,
            style: const TextStyle(
              fontSize: 11,
              color: _PC.inkMid,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  showIzinPopup
// ════════════════════════════════════════════════════════════════════════════

void showIzinPopup(BuildContext context) => showDialog(
  context: context,
  barrierColor: Colors.black54,
  builder: (_) => const _IzinPopup(),
);

class _IzinPopup extends StatefulWidget {
  const _IzinPopup();
  @override
  State<_IzinPopup> createState() => _IzinPopupState();
}

class _IzinPopupState extends State<_IzinPopup> {
  static const _color = Color(0xFF0B1F5E);
  String? _jenis;
  DateTime _mulai = DateTime.now();
  DateTime _selesai = DateTime.now();
  final _alasan = TextEditingController();
  String? _bukti;
  bool _busy = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pick(bool start) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _mulai : _selesai,
      firstDate: DateTime.now().subtract(const Duration(days: 7)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (c, ch) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _color,
            onPrimary: Colors.white,
          ),
        ),
        child: ch!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (start) {
          _mulai = picked;
          if (_selesai.isBefore(picked)) _selesai = picked;
        } else {
          _selesai = picked;
        }
      });
    }
  }

  void _submit() async {
    if (_jenis == null) {
      _toast(context, 'Pilih jenis izin', err: true);
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      _toast(context, 'Alasan wajib diisi', err: true);
      return;
    }
    setState(() => _busy = true);

    final ok = await ApiService.instance.kirimPengajuan(
      jenis: _jenis!,
      tanggalMulai:
          '${_mulai.year}-${_mulai.month.toString().padLeft(2, '0')}-${_mulai.day.toString().padLeft(2, '0')}',
      tanggalSelesai:
          '${_selesai.year}-${_selesai.month.toString().padLeft(2, '0')}-${_selesai.day.toString().padLeft(2, '0')}',
      alasan: _alasan.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(
      context,
      ok
          ? 'Pengajuan "$_jenis" berhasil dikirim!'
          : 'Gagal mengirim. Coba lagi.',
      err: !ok,
    );
  }

  @override
  Widget build(BuildContext context) => _PopupShell(
    title: 'Form Pengajuan Izin',
    headerColor: const Color(0xFF0B1F5E),
    headerIcon: Icons.event_available_rounded,
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('JENIS IZIN'),
          DropdownButtonFormField<String>(
            value: _jenis,
            hint: const Text(
              'Pilih jenis izin',
              style: TextStyle(fontSize: 13.5, color: _PC.inkLight),
            ),
            decoration: _dec(''),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
            items: [
              'Izin Sakit',
              'Izin Keperluan Keluarga',
              'Izin Urusan Administrasi',
              'Izin Keperluan Lainnya',
            ].map((j) => DropdownMenuItem(value: j, child: Text(j))).toList(),
            onChanged: (v) => setState(() => _jenis = v),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('TANGGAL MULAI'),
                    _dateTile(
                      _fmt(_mulai),
                      () => _pick(true),
                      active: true,
                      color: _color,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('TANGGAL SELESAI'),
                    _dateTile(
                      _fmt(_selesai),
                      () => _pick(false),
                      active: true,
                      color: _color,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _label('ALASAN IZIN'),
          TextFormField(
            controller: _alasan,
            maxLines: 4,
            decoration: _dec(
              'Contoh: ada keperluan keluarga / urusan administrasi penting...',
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
          ),
          const SizedBox(height: 14),
          _label('BUKTI (OPSIONAL)'),
          _fileRow(
            fileName: _bukti,
            activeColor: _color,
            onTap: () => setState(() => _bukti = 'bukti_izin.pdf'),
          ),
          const SizedBox(height: 4),
          const Text(
            'Format: .pdf, .png, .jpg, .heic',
            style: TextStyle(fontSize: 11, color: _PC.inkLight),
          ),
          const SizedBox(height: 20),
          _btn(
            label: _busy ? 'Mengirim...' : 'Kirim Pengajuan',
            onPressed: _busy ? () {} : _submit,
            color: _color,
          ),
        ],
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  showAbsenDaruratPopup — FIX UTAMA: overflow + onSuccess callback
// ════════════════════════════════════════════════════════════════════════════

void showAbsenDaruratPopup(BuildContext context, {VoidCallback? onSuccess}) =>
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      barrierDismissible: false,
      builder: (_) => _DaruratPopup(onSuccess: onSuccess),
    );

class _DaruratPopup extends StatefulWidget {
  final VoidCallback? onSuccess;
  const _DaruratPopup({this.onSuccess});
  @override
  State<_DaruratPopup> createState() => _DaruratPopupState();
}

class _DaruratPopupState extends State<_DaruratPopup> {
  static const _color = Color(0xFFDC2626);

  String? _jenis;
  String _gps = 'Meminta lokasi...';
  bool _gpsOk = false;
  File? _photo;
  bool _busy = false;
  final _alasanCtrl = TextEditingController();

  Position? _position;

  late Timer _timer;
  late String _time;
  late String _date;

  @override
  void initState() {
    super.initState();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _fetchGps();
  }

  @override
  void dispose() {
    _timer.cancel();
    _alasanCtrl.dispose();
    super.dispose();
  }

  void _tick() {
    final n = DateTime.now();
    const d = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    if (!mounted) return;
    setState(() {
      _time =
          '${n.hour.toString().padLeft(2, '0')}.${n.minute.toString().padLeft(2, '0')}.${n.second.toString().padLeft(2, '0')}';
      _date = '${d[n.weekday - 1]}, ${n.day} ${m[n.month - 1]} ${n.year}';
    });
  }

  Future<void> _fetchGps() async {
    setState(() {
      _gps = 'Mengambil lokasi GPS...';
      _gpsOk = false;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _gps = 'Layanan GPS tidak aktif');
        return;
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        setState(() => _gps = 'Izin lokasi ditolak');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      if (!mounted) return;
      setState(() {
        _position = pos;
        _gps =
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (±${pos.accuracy.toStringAsFixed(0)}m)';
        _gpsOk = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _gps = 'Gagal: $e');
    }
  }

  Future<void> _takeSelfie() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 70,
        maxWidth: 1024,
      );
      if (picked != null && mounted) {
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = 'darurat_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final saved = await File(
          picked.path,
        ).copy(p.join(appDir.path, fileName));
        setState(() => _photo = saved);
      }
    } catch (e) {
      _toast(context, 'Tidak dapat membuka kamera: $e', err: true);
    }
  }

  void _submit() async {
    if (_jenis == null) {
      _toast(context, 'Pilih jenis absensi (Masuk / Pulang)', err: true);
      return;
    }
    if (_photo == null) {
      _toast(context, 'Ambil foto selfie terlebih dahulu', err: true);
      return;
    }
    if (_alasanCtrl.text.trim().isEmpty) {
      _toast(context, 'Alasan absen darurat wajib diisi', err: true);
      return;
    }
    if (_position == null) {
      _toast(
        context,
        'GPS belum tersedia. Tunggu atau tap Refresh GPS.',
        err: true,
      );
      return;
    }

    setState(() => _busy = true);

    final result = await ApiService.instance.absenDarurat(
      photoFile: _photo!,
      latitude: _position!.latitude,
      longitude: _position!.longitude,
      jenis: _jenis!,
      alasan: _alasanCtrl.text.trim(),
    );

    if (!mounted) return;
    Navigator.of(context).pop();

    // ── FIX: panggil onSuccess agar dashboard auto-refresh ────────────────
    if (result['success'] == true) {
      widget.onSuccess?.call();
    }

    _toast(
      context,
      result['success']
          ? 'Absen darurat "$_jenis" dikirim.\nMenunggu verifikasi admin.'
          : (result['message'] ?? 'Absen darurat gagal'),
      err: !result['success'],
    );
  }

  @override
  Widget build(BuildContext context) => _PopupShell(
    title: 'Absen Darurat',
    headerColor: _color,
    headerIcon: Icons.warning_amber_rounded,
    // ── FIX: body dibungkus SingleChildScrollView agar tidak overflow ──────
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Banner peringatan ──────────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _color.withOpacity(0.35)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: Color(0xFFDC2626),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Gunakan fitur ini hanya saat kamu tidak bisa absen di lokasi kantor. '
                    'Absensi akan menunggu verifikasi admin.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFFDC2626),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Jenis Absensi ──────────────────────────────────────────────
          _label('JENIS ABSENSI'),
          DropdownButtonFormField<String>(
            value: _jenis,
            hint: const Text(
              'Pilih Masuk atau Pulang',
              style: TextStyle(fontSize: 13.5, color: _PC.inkLight),
            ),
            decoration: _dec('').copyWith(
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide(color: _color.withOpacity(0.4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(11),
                borderSide: BorderSide(color: _color, width: 1.5),
              ),
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
            items: const [
              DropdownMenuItem(value: 'Masuk', child: Text('Absen Masuk')),
              DropdownMenuItem(value: 'Pulang', child: Text('Absen Pulang')),
            ],
            onChanged: (v) => setState(() => _jenis = v),
          ),
          const SizedBox(height: 14),

          // ── Alasan Darurat ─────────────────────────────────────────────
          _label('ALASAN ABSEN DARURAT (WAJIB)'),
          TextFormField(
            controller: _alasanCtrl,
            maxLines: 3,
            decoration:
                _dec(
                  'Contoh: sedang dinas luar kota / kunjungan pelanggan...',
                  icon: Icons.notes_rounded,
                ).copyWith(
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide(color: _color, width: 1.5),
                  ),
                ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
          ),
          const SizedBox(height: 14),

          // ── Foto Selfie ────────────────────────────────────────────────
          _label('FOTO SELFIE'),
          GestureDetector(
            onTap: _busy ? null : _takeSelfie,
            child: Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                color: _photo != null
                    ? Colors.transparent
                    : const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _photo != null
                      ? _PC.green.withOpacity(0.5)
                      : Colors.transparent,
                  width: 1.5,
                ),
              ),
              child: _photo != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(_photo!, fit: BoxFit.cover),
                          Positioned(
                            bottom: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.refresh_rounded,
                                    size: 13,
                                    color: Colors.white,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Ulangi',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 6,
                            left: 6,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: _PC.green,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.camera_alt_outlined,
                          size: 28,
                          color: Colors.white30,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap untuk ambil foto selfie',
                          style: TextStyle(
                            color: Colors.white38,
                            fontSize: 12.5,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Gunakan kamera depan',
                          style: TextStyle(color: Colors.white24, fontSize: 11),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 14),

          // ── GPS & Waktu ────────────────────────────────────────────────
          _label('INFORMASI LOKASI & WAKTU'),
          Row(
            children: [
              Expanded(
                child: _infoCard(
                  label: 'GPS (Lokasi Darurat)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _gpsOk
                                ? Icons.location_on_rounded
                                : Icons.location_searching_rounded,
                            size: 13,
                            color: _gpsOk ? _PC.green : _PC.orange,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _gps,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: _gpsOk ? _PC.green : _PC.orange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!_gpsOk)
                        GestureDetector(
                          onTap: _fetchGps,
                          child: const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text(
                              'Refresh GPS',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: _PC.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _infoCard(
                  label: 'WAKTU',
                  child: Text(
                    '$_date\npukul $_time',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _PC.ink,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── Tombol Kirim ───────────────────────────────────────────────
          _btn(
            label: _busy ? 'Mengirim...' : 'Kirim Absen Darurat',
            icon: Icons.warning_amber_rounded,
            onPressed: _busy ? () {} : _submit,
            color: _color,
          ),
        ],
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  showPinjamanPopup
// ════════════════════════════════════════════════════════════════════════════

void showPinjamanPopup(BuildContext context) => showDialog(
  context: context,
  barrierColor: Colors.black54,
  builder: (_) => const _PinjamanPopup(),
);

class _PinjamanPopup extends StatefulWidget {
  const _PinjamanPopup();
  @override
  State<_PinjamanPopup> createState() => _PinjamanPopupState();
}

class _PinjamanPopupState extends State<_PinjamanPopup> {
  static const _color = Color(0xFF0B1F5E);
  final _nom = TextEditingController();
  final _alasan = TextEditingController();
  int? _tenor;
  bool _more = false;
  bool _busy = false;

  final _tenors = [1, 2, 3, 4, 5, 6, 8, 10, 12];

  @override
  void dispose() {
    _nom.dispose();
    _alasan.dispose();
    super.dispose();
  }

  int _cicilan() {
    final n =
        int.tryParse(_nom.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
    if (_tenor == null || _tenor == 0) return 0;
    return (n / _tenor!).ceil();
  }

  String _fmt(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  void _submit() async {
    final nom =
        int.tryParse(_nom.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
    if (nom < 100000) {
      _toast(context, 'Nominal minimal Rp 100.000', err: true);
      return;
    }
    if (_tenor == null) {
      _toast(context, 'Pilih tenor pinjaman', err: true);
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      _toast(context, 'Alasan pinjaman wajib diisi', err: true);
      return;
    }
    setState(() => _busy = true);
    // TODO: implement kirimPinjaman API call
    await Future.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(context, 'Pengajuan pinjaman berhasil dikirim!');
  }

  @override
  Widget build(BuildContext context) => _PopupShell(
    title: 'Pengajuan Pinjaman',
    headerColor: const Color(0xFFB45309),
    headerIcon: Icons.account_balance_wallet_outlined,
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('NOMINAL PINJAMAN'),
          TextFormField(
            controller: _nom,
            keyboardType: TextInputType.number,
            decoration: _dec(
              'Contoh: 5.000.000',
              icon: Icons.attach_money_rounded,
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),

          _label('TENOR (BULAN)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (_more ? _tenors : _tenors.take(5).toList()).map((t) {
              final sel = _tenor == t;
              return GestureDetector(
                onTap: () => setState(() => _tenor = t),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: sel ? _color : _PC.bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: sel ? _color : _PC.divider,
                      width: sel ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    '$t bln',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: sel ? Colors.white : _PC.inkMid,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (!_more)
            GestureDetector(
              onTap: () => setState(() => _more = true),
              child: const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Lihat tenor lebih lama...',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _PC.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 14),

          if (_tenor != null) ...[
            _infoCard(
              label: 'ESTIMASI CICILAN/BULAN',
              child: Text(
                'Rp ${_fmt(_cicilan())} / bulan',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _PC.ink,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          _label('ALASAN PINJAMAN'),
          TextFormField(
            controller: _alasan,
            maxLines: 3,
            decoration: _dec(
              'Jelaskan keperluan pinjaman...',
              icon: Icons.notes_rounded,
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
          ),
          const SizedBox(height: 20),

          _btn(
            label: _busy ? 'Mengirim...' : 'Kirim Pengajuan Pinjaman',
            onPressed: _busy ? () {} : _submit,
            color: const Color(0xFFB45309),
            icon: Icons.account_balance_wallet_outlined,
          ),
        ],
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  showTukarLiburPopup
// ════════════════════════════════════════════════════════════════════════════

void showTukarLiburPopup(BuildContext context) => showDialog(
  context: context,
  barrierColor: Colors.black54,
  builder: (_) => const _TukarLiburPopup(),
);

class _TukarLiburPopup extends StatefulWidget {
  const _TukarLiburPopup();
  @override
  State<_TukarLiburPopup> createState() => _TukarLiburPopupState();
}

class _TukarLiburPopupState extends State<_TukarLiburPopup> {
  static const _color = Color(0xFF0891B2);
  DateTime? _asli;
  DateTime? _pengganti;
  final _alasan = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _alasan.dispose();
    super.dispose();
  }

  String _fmt(DateTime? d) => d == null
      ? 'Pilih tanggal'
      : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pick(bool isAsli) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (c, ch) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _color,
            onPrimary: Colors.white,
          ),
        ),
        child: ch!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isAsli)
          _asli = picked;
        else
          _pengganti = picked;
      });
    }
  }

  void _submit() async {
    if (_asli == null || _pengganti == null) {
      _toast(context, 'Kedua tanggal wajib dipilih', err: true);
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      _toast(context, 'Alasan wajib diisi', err: true);
      return;
    }
    setState(() => _busy = true);
    final ok = await ApiService.instance.kirimPengajuan(
      jenis: 'Tukar Libur',
      tanggalMulai:
          '${_asli!.year}-${_asli!.month.toString().padLeft(2, '0')}-${_asli!.day.toString().padLeft(2, '0')}',
      tanggalSelesai:
          '${_pengganti!.year}-${_pengganti!.month.toString().padLeft(2, '0')}-${_pengganti!.day.toString().padLeft(2, '0')}',
      alasan: _alasan.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(
      context,
      ok ? 'Pengajuan Tukar Libur berhasil dikirim!' : 'Gagal mengirim.',
      err: !ok,
    );
  }

  @override
  Widget build(BuildContext context) => _PopupShell(
    title: 'Pengajuan Tukar Libur',
    headerColor: _color,
    headerIcon: Icons.compare_arrows_rounded,
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('TANGGAL HARI KERJA (JADI MASUK)'),
                    _dateTile(
                      _fmt(_asli),
                      () => _pick(true),
                      active: _asli != null,
                      color: _color,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('TANGGAL LIBUR PENGGANTI (JADI LIBUR)'),
                    _dateTile(
                      _fmt(_pengganti),
                      () => _pick(false),
                      active: _pengganti != null,
                      color: _color,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _label('ALASAN/CATATAN (WAJIB)'),
          TextFormField(
            controller: _alasan,
            maxLines: 4,
            decoration: _dec(
              'Contoh: acara keluarga',
              icon: Icons.notes_rounded,
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
          ),
          const SizedBox(height: 20),
          _btn(
            label: _busy ? 'Mengirim...' : 'Kirim Pengajuan Tukar Libur',
            onPressed: _busy ? () {} : _submit,
            color: _color,
            icon: Icons.compare_arrows_rounded,
          ),
        ],
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  showDataNocPopup
// ════════════════════════════════════════════════════════════════════════════

void showDataNocPopup(BuildContext context) => showDialog(
  context: context,
  barrierColor: Colors.black54,
  builder: (_) => const _NocPopup(),
);

class _NocPopup extends StatefulWidget {
  const _NocPopup();
  @override
  State<_NocPopup> createState() => _NocPopupState();
}

class _NocPopupState extends State<_NocPopup> {
  static const _color = Color(0xFF0B1F5E);
  DateTime _tgl = DateTime.now();
  late String _jam;
  final _perubahan = TextEditingController();
  String? _before, _after;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _jam =
        '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _perubahan.dispose();
    super.dispose();
  }

  String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pickTgl() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tgl,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now(),
      builder: (c, ch) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _color,
            onPrimary: Colors.white,
          ),
        ),
        child: ch!,
      ),
    );
    if (picked != null) setState(() => _tgl = picked);
  }

  Future<void> _pickJam() async {
    final sp = _jam.split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: int.parse(sp[0]), minute: int.parse(sp[1])),
    );
    if (picked != null) {
      setState(
        () => _jam =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  void _submit() async {
    if (_perubahan.text.trim().isEmpty) {
      _toast(context, 'Deskripsi perubahan wajib diisi', err: true);
      return;
    }
    setState(() => _busy = true);

    final ok = await ApiService.instance.kirimNoc(
      tanggal:
          '${_tgl.year}-${_tgl.month.toString().padLeft(2, '0')}-${_tgl.day.toString().padLeft(2, '0')}',
      jam: '$_jam:00',
      perubahan: _perubahan.text,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    _toast(
      context,
      ok
          ? 'Data NOC ${_fmt(_tgl)} pukul $_jam berhasil disimpan!'
          : 'Gagal menyimpan.',
      err: !ok,
    );
  }

  @override
  Widget build(BuildContext context) => _PopupShell(
    title: 'Input Data NOC',
    headerColor: const Color(0xFF0B1F5E),
    headerIcon: Icons.router_outlined,
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('TANGGAL'),
                    _dateTile(
                      _fmt(_tgl),
                      _pickTgl,
                      active: true,
                      color: _color,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('JAM'),
                    GestureDetector(
                      onTap: _pickJam,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: _PC.bg,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: _color.withOpacity(0.4),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 15,
                              color: _PC.inkLight,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _jam,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: _PC.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          _label('PERUBAHAN'),
          TextFormField(
            controller: _perubahan,
            maxLines: 4,
            decoration: _dec(
              'Contoh: update routing mikrotik site baros',
              icon: Icons.edit_note_rounded,
            ),
            style: const TextStyle(fontSize: 13.5, color: _PC.ink),
          ),
          const SizedBox(height: 14),

          _label('FOTO BEFORE'),
          _fileRow(
            fileName: _before,
            activeColor: _color,
            onTap: () => setState(() => _before = 'foto_before.jpg'),
          ),
          const SizedBox(height: 12),

          _label('FOTO AFTER'),
          _fileRow(
            fileName: _after,
            activeColor: _color,
            onTap: () => setState(() => _after = 'foto_after.jpg'),
          ),
          const SizedBox(height: 20),

          _btn(
            label: _busy ? 'Mengirim...' : 'Kirim Data NOC',
            onPressed: _busy ? () {} : _submit,
            color: _color,
            icon: Icons.router_outlined,
          ),
        ],
      ),
    ),
  );
}
