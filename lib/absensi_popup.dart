// ================================================================
//  absensi_popup.dart
//  Widget popup Absen Masuk / Absen Pulang
//  dengan kamera selfie + validasi GPS
//
//  Tambahkan ke pubspec.yaml:
//    geolocator: ^12.0.0
//    image_picker: ^1.1.2
//
//  AndroidManifest.xml — tambahkan:
//    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
//    <uses-permission android:name="android.permission.CAMERA"/>
//
//  ios/Runner/Info.plist — tambahkan:
//    <key>NSLocationWhenInUseUsageDescription</key>
//    <string>Dibutuhkan untuk validasi lokasi absensi</string>
//    <key>NSCameraUsageDescription</key>
//    <string>Dibutuhkan untuk foto selfie absensi</string>
// ================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';

// ── Warna & konstanta ───────────────────────────────────────────────────────
class _C {
  static const bg = Color(0xFFF4F6FA);
  static const surface = Colors.white;
  static const ink = Color(0xFF0F172A);
  static const inkMid = Color(0xFF64748B);
  static const inkLight = Color(0xFFADB5C7);
  static const divider = Color(0xFFEAECF2);
  static const accent = Color(0xFF1D4ED8);
  static const green = Color(0xFF059669);
  static const greenSoft = Color(0xFFECFDF5);
  static const orange = Color(0xFFD97706);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);
  static const navyDark = Color(0xFF0B1F5E);
}

// ════════════════════════════════════════════════════════════════════════════
//  showAbsenMasukPopup / showAbsenPulangPopup  — entry points
// ════════════════════════════════════════════════════════════════════════════

Future<void> showAbsenMasukPopup(
  BuildContext context, {
  VoidCallback? onSuccess,
}) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AbsensiPopup(isMasuk: true, onSuccess: onSuccess),
  );
}

Future<void> showAbsenPulangPopup(
  BuildContext context, {
  VoidCallback? onSuccess,
}) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AbsensiPopup(isMasuk: false, onSuccess: onSuccess),
  );
}

// ════════════════════════════════════════════════════════════════════════════
//  _AbsensiPopup  — stateful widget utama
// ════════════════════════════════════════════════════════════════════════════

class _AbsensiPopup extends StatefulWidget {
  final bool isMasuk;
  final VoidCallback? onSuccess;

  const _AbsensiPopup({required this.isMasuk, this.onSuccess});

  @override
  State<_AbsensiPopup> createState() => _AbsensiPopupState();
}

class _AbsensiPopupState extends State<_AbsensiPopup>
    with SingleTickerProviderStateMixin {
  // ── State ─────────────────────────────────────────────────────────
  File? _photo;
  Position? _position;
  String _gpsStatus = 'Belum mendapatkan lokasi';
  bool _gpsLoading = false;
  bool _submitting = false;
  String? _errorMsg;
  String? _successMsg;

  // Step: 0=foto, 1=lokasi, 2=kirim
  int _step = 0;

  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _ctrl.forward();
    // Auto-fetch GPS
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchGPS());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ── Ambil GPS ─────────────────────────────────────────────────────
  Future<void> _fetchGPS() async {
    setState(() {
      _gpsLoading = true;
      _gpsStatus = 'Mengambil lokasi GPS...';
      _errorMsg = null;
    });

    try {
      // Cek service
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() {
          _gpsStatus = 'Layanan lokasi tidak aktif';
          _gpsLoading = false;
        });
        _showError('Aktifkan GPS di pengaturan perangkat Anda.');
        return;
      }

      // Cek permission
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) {
          setState(() {
            _gpsStatus = 'Izin lokasi ditolak';
            _gpsLoading = false;
          });
          _showError('Izinkan akses lokasi untuk absensi.');
          return;
        }
      }
      if (perm == LocationPermission.deniedForever) {
        setState(() {
          _gpsStatus = 'Izin lokasi diblokir';
          _gpsLoading = false;
        });
        _showError(
          'Buka Pengaturan > Aplikasi > Izin untuk mengaktifkan lokasi.',
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _position = pos;
        _gpsStatus =
            '${pos.latitude.toStringAsFixed(6)}, ${pos.longitude.toStringAsFixed(6)}';
        _gpsLoading = false;
        if (_step == 1) _step = 1; // stays on step 1 to confirm
      });
    } catch (e) {
      setState(() {
        _gpsStatus = 'Gagal: $e';
        _gpsLoading = false;
      });
    }
  }

  // ── Ambil foto selfie ─────────────────────────────────────────────
  Future<void> _takeSelfie() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 70,
        maxWidth: 1024,
      );
      if (picked != null) {
        setState(() {
          _photo = File(picked.path);
          _step = _position != null ? 1 : 1;
        });
      }
    } catch (e) {
      _showError('Tidak dapat membuka kamera: $e');
    }
  }

  // ── Submit absensi ────────────────────────────────────────────────
  Future<void> _submit() async {
    if (_photo == null) {
      _showError('Foto selfie belum diambil.');
      return;
    }
    if (_position == null) {
      _showError('GPS belum tersedia. Coba refresh lokasi.');
      return;
    }

    setState(() {
      _submitting = true;
      _errorMsg = null;
    });

    final result = widget.isMasuk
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

    setState(() {
      _submitting = false;
    });

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>?;
      setState(() {
        _successMsg = widget.isMasuk
            ? 'Absen masuk berhasil!\nJam: ${data?['jam'] ?? ''} · ${data?['status'] ?? ''}'
            : 'Absen pulang berhasil!\nJam: ${data?['jam'] ?? ''}';
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) {
        Navigator.of(context).pop();
        widget.onSuccess?.call();
      }
    } else {
      _showError(result['message'] ?? 'Absensi gagal');
    }
  }

  void _showError(String msg) => setState(() => _errorMsg = msg);

  // ── Build ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final headerColor = widget.isMasuk ? _C.navyDark : _C.green;
    final title = widget.isMasuk ? 'Absen Masuk' : 'Absen Pulang';
    final headerIcon = widget.isMasuk
        ? Icons.login_rounded
        : Icons.logout_rounded;

    return ScaleTransition(
      scale: _scale,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Container(
          decoration: BoxDecoration(
            color: _C.surface,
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
                // ── Header
                Container(
                  color: headerColor,
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(headerIcon, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const Spacer(),
                      if (!_submitting)
                        Material(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () async {
                              await _ctrl.reverse(from: 1.0);
                              if (mounted) Navigator.of(context).pop();
                            },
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

                // ── Body
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                  child: _successMsg != null
                      ? _buildSuccess(_successMsg!)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Foto selfie section
                            _sectionLabel('FOTO SELFIE'),
                            const SizedBox(height: 8),
                            _buildSelfieArea(),
                            const SizedBox(height: 16),

                            // GPS section
                            _sectionLabel('LOKASI GPS'),
                            const SizedBox(height: 8),
                            _buildGpsArea(),
                            const SizedBox(height: 18),

                            // Error
                            if (_errorMsg != null) ...[
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: _C.redSoft,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _C.red.withOpacity(0.25),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      size: 16,
                                      color: _C.red,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _errorMsg!,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: _C.red,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Submit button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed:
                                    (_photo == null ||
                                        _position == null ||
                                        _submitting)
                                    ? null
                                    : _submit,
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        widget.isMasuk
                                            ? Icons.login_rounded
                                            : Icons.logout_rounded,
                                        size: 18,
                                      ),
                                label: Text(
                                  _submitting
                                      ? 'Mengirim...'
                                      : (widget.isMasuk
                                            ? 'Absen Masuk'
                                            : 'Absen Pulang'),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: headerColor,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: _C.inkLight,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),

                            // Hint
                            if (_photo == null || _position == null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  _photo == null && _position == null
                                      ? 'Ambil foto selfie dan pastikan GPS aktif'
                                      : _photo == null
                                      ? 'Ambil foto selfie terlebih dahulu'
                                      : 'Tunggu GPS selesai atau tap Refresh',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: _C.inkLight,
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
      ),
    );
  }

  // ── Selfie preview / tombol kamera ───────────────────────────────
  Widget _buildSelfieArea() {
    if (_photo != null) {
      return Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              _photo!,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: GestureDetector(
              onTap: _takeSelfie,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.refresh_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Ulangi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Checkmark overlay
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _C.green,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: _takeSelfie,
      child: Container(
        height: 140,
        width: double.infinity,
        decoration: BoxDecoration(
          color: _C.bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _C.divider, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _C.accent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: _C.accent,
                size: 26,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Tap untuk Ambil Foto Selfie',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _C.ink,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Gunakan kamera depan',
              style: TextStyle(fontSize: 11.5, color: _C.inkLight),
            ),
          ],
        ),
      ),
    );
  }

  // ── GPS info card ────────────────────────────────────────────────
  Widget _buildGpsArea() {
    final hasGps = _position != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: hasGps ? _C.greenSoft : _C.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasGps ? _C.green.withOpacity(0.35) : _C.divider,
          width: hasGps ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasGps
                    ? Icons.location_on_rounded
                    : Icons.location_searching_rounded,
                size: 16,
                color: hasGps
                    ? _C.green
                    : (_gpsLoading ? _C.orange : _C.inkLight),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _gpsLoading ? 'Mengambil lokasi...' : _gpsStatus,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: hasGps ? FontWeight.w600 : FontWeight.normal,
                    color: hasGps
                        ? _C.green
                        : (_gpsLoading ? _C.orange : _C.inkMid),
                  ),
                ),
              ),
              if (_gpsLoading)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _C.orange,
                  ),
                )
              else if (!hasGps)
                GestureDetector(
                  onTap: _fetchGPS,
                  child: const Text(
                    'Refresh',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _C.accent,
                    ),
                  ),
                ),
            ],
          ),
          if (hasGps) ...[
            const SizedBox(height: 6),
            Text(
              'Akurasi: ±${_position!.accuracy.toStringAsFixed(0)}m',
              style: const TextStyle(fontSize: 11, color: _C.green),
            ),
          ],
        ],
      ),
    );
  }

  // ── Success state ────────────────────────────────────────────────
  Widget _buildSuccess(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _C.greenSoft,
              borderRadius: BorderRadius.circular(32),
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: _C.green,
              size: 36,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _C.ink,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Menutup...',
            style: TextStyle(fontSize: 12, color: _C.inkLight),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      color: _C.inkLight,
      letterSpacing: 0.9,
    ),
  );
}
