import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://192.168.18.54/panhanet_backend';

  static final ApiService instance = ApiService._init();
  ApiService._init();

  String? _token;
  int? _userId;
  String? _username;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  Map<String, dynamic> _decode(http.Response res) {
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'status': 'error',
        'message': 'Response tidak valid',
        'data': null,
      };
    }
  }

  bool _isOk(Map<String, dynamic> json) => json['status'] == 'success';

  // ═══════════════════════════════════════════════════════════════════
  //  AUTH
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> login(String username, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username, 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      final json = _decode(res);
      if (_isOk(json) && json['data'] != null) {
        final data = json['data'] as Map<String, dynamic>;
        _token = data['token']?.toString();
        _userId = int.tryParse(data['id']?.toString() ?? '');
        _username = data['username']?.toString();
        return data;
      }
    } catch (e) {
      print('Login error: $e');
    }
    return null;
  }

  void logout() {
    _token = null;
    _userId = null;
    _username = null;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  LOKASI & JAM KERJA
  // ═══════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> getLokasi() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/lokasi'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json) && json['data'] is List) {
        return List<Map<String, dynamic>>.from(json['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>?> getJamKerja() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/jam_kerja'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json)) return json['data'] as Map<String, dynamic>?;
    } catch (_) {}
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  ABSENSI NORMAL — Masuk & Pulang
  // ═══════════════════════════════════════════════════════════════════

  /// Absen Masuk normal — wajib dalam radius kantor
  Future<Map<String, dynamic>> absenMasuk({
    required File photoFile,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/absensi/masuk');
      final req = http.MultipartRequest('POST', uri);
      if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
      req.fields['latitude'] = latitude.toString();
      req.fields['longitude'] = longitude.toString();
      req.files.add(await http.MultipartFile.fromPath('photo', photoFile.path));

      final streamedRes = await req.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamedRes);
      final json = _decode(res);

      return {
        'success': _isOk(json),
        'message': json['message'] ?? '',
        'data': json['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  /// Absen Pulang normal — wajib dalam radius kantor
  Future<Map<String, dynamic>> absenPulang({
    required File photoFile,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/absensi/pulang');
      final req = http.MultipartRequest('POST', uri);
      if (_token != null) req.headers['Authorization'] = 'Bearer $_token';
      req.fields['latitude'] = latitude.toString();
      req.fields['longitude'] = longitude.toString();
      req.files.add(await http.MultipartFile.fromPath('photo', photoFile.path));

      final streamedRes = await req.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamedRes);
      final json = _decode(res);

      return {
        'success': _isOk(json),
        'message': json['message'] ?? '',
        'data': json['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  //  ABSEN DARURAT — di luar radius, wajib alasan + foto
  // ═══════════════════════════════════════════════════════════════════

  /// Kirim absen darurat
  ///
  /// [photoFile]  : File foto selfie dari image_picker
  /// [latitude]   : Koordinat user saat ini
  /// [longitude]  : Koordinat user saat ini
  /// [jenis]      : 'Masuk' atau 'Pulang'
  /// [alasan]     : Alasan kenapa absen darurat (wajib)
  ///
  /// Return: { 'success': bool, 'message': String, 'data': Map? }
  Future<Map<String, dynamic>> absenDarurat({
    required File photoFile,
    required double latitude,
    required double longitude,
    required String jenis, // 'Masuk' | 'Pulang'
    required String alasan,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/absensi_darurat');
      final req = http.MultipartRequest('POST', uri);
      if (_token != null) req.headers['Authorization'] = 'Bearer $_token';

      req.fields['latitude'] = latitude.toString();
      req.fields['longitude'] = longitude.toString();
      req.fields['jenis'] = jenis;
      req.fields['alasan'] = alasan;
      req.files.add(await http.MultipartFile.fromPath('photo', photoFile.path));

      final streamedRes = await req.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamedRes);
      final json = _decode(res);

      return {
        'success': _isOk(json),
        'message': json['message'] ?? '',
        'data': json['data'],
      };
    } catch (e) {
      return {'success': false, 'message': 'Koneksi gagal: $e'};
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  //  ABSENSI — data & riwayat
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> getAbsensiData(String username) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/absensi/$username'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json)) return json['data'] as Map<String, dynamic>?;
    } catch (_) {}
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  //  PROFILE
  // ═══════════════════════════════════════════════════════════════════

  Future<Map<String, dynamic>?> getProfile(String username) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/profile/$username'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json)) return json['data'] as Map<String, dynamic>?;
    } catch (_) {}
    return null;
  }

  Future<bool> updateDisplayName(String username, String displayName) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/profile/update'),
            headers: _headers,
            body: jsonEncode({'user_id': _userId, 'display_name': displayName}),
          )
          .timeout(const Duration(seconds: 10));
      return _isOk(_decode(res));
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateBiodata(
    String username, {
    required String tanggalLahir,
    required String alamat,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/profile/update'),
            headers: _headers,
            body: jsonEncode({
              'user_id': _userId,
              'tanggal_lahir': tanggalLahir,
              'alamat': alamat,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return _isOk(_decode(res));
    } catch (_) {
      return false;
    }
  }

  Future<bool> updatePassword(
    String username,
    String oldPassword,
    String newPassword,
  ) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/profile/password'),
            headers: _headers,
            body: jsonEncode({
              'old_password': oldPassword,
              'new_password': newPassword,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return _isOk(_decode(res));
    } catch (_) {
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  //  PENGAJUAN, PINJAMAN, NOTIFIKASI, NOC, STATS
  // ═══════════════════════════════════════════════════════════════════

  Future<bool> kirimPengajuan({
    required String jenis,
    required String tanggalMulai,
    String? tanggalSelesai,
    required String alasan,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/pengajuan/kirim'),
            headers: _headers,
            body: jsonEncode({
              'jenis': jenis,
              'tanggal_mulai': tanggalMulai,
              'tanggal_selesai': tanggalSelesai ?? tanggalMulai,
              'alasan': alasan,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return _isOk(_decode(res));
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getRiwayatPengajuan(
    String username,
  ) async {
    try {
      final res = await http
          .get(
            Uri.parse('$baseUrl/api/pengajuan/riwayat/$username'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json) && json['data'] is List) {
        return List<Map<String, dynamic>>.from(json['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<List<Map<String, dynamic>>> getPinjaman(String username) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/pinjaman/$username'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json) && json['data'] is List) {
        return List<Map<String, dynamic>>.from(json['data']);
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, dynamic>?> getNotifikasi(String username) async {
    try {
      final res = await http
          .get(
            Uri.parse('$baseUrl/api/notifikasi/$username'),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json)) return json['data'] as Map<String, dynamic>?;
    } catch (_) {}
    return null;
  }

  Future<bool> kirimNoc({
    required String tanggal,
    required String jam,
    required String perubahan,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/noc/kirim'),
            headers: _headers,
            body: jsonEncode({
              'tanggal': tanggal,
              'jam': jam,
              'perubahan': perubahan,
            }),
          )
          .timeout(const Duration(seconds: 10));
      return _isOk(_decode(res));
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> getStats(String username) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/api/stats/$username'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final json = _decode(res);
      if (_isOk(json)) return json['data'] as Map<String, dynamic>?;
    } catch (_) {}
    return null;
  }
}
