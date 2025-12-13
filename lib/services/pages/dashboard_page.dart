import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../layout/dashboard_layout.dart';
import 'add_jenis_kamar_modal.dart';
import 'edit_jenis_kamar_modal.dart';

// ================= MODEL FASILITAS =====================
class Fasilitas {
  final String idFasilitas;
  final String namaFasilitas;
  final String iconFasilitas;

  Fasilitas({
    required this.idFasilitas,
    required this.namaFasilitas,
    required this.iconFasilitas,
  });

  factory Fasilitas.fromJson(Map<String, dynamic> json) {
    return Fasilitas(
      idFasilitas: json['id_fasilitas'].toString(),
      namaFasilitas: json['nama_fasilitas'] ?? '',
      iconFasilitas: json['icon_fasilitas'] ?? '',
    );
  }
}

// ================= MODEL JENIS KAMAR =====================
class JenisKamar {
  final int idJenisKamar;
  final String jenisKasur;
  final int hargaPermalam;
  final String deskripsi;
  final String urlGambar;
  final List<Fasilitas> fasilitas;

  JenisKamar({
    required this.idJenisKamar,
    required this.jenisKasur,
    required this.hargaPermalam,
    required this.deskripsi,
    required this.urlGambar,
    required this.fasilitas,
  });

  factory JenisKamar.fromJson(Map<String, dynamic> json) {
    return JenisKamar(
      idJenisKamar: json['id_jenis_kamar'] ?? 0,
      jenisKasur: json['jenis_kasur'] ?? '',
      hargaPermalam: json['harga_permalam'] ?? 0,
      deskripsi: json['deskripsi'] ?? '',
      urlGambar: json['url_gambar'] ?? '',
      fasilitas:
          (json['fasilitas'] as List?)
              ?.map((f) => Fasilitas.fromJson(f))
              .toList() ??
          [],
    );
  }
}

// ================= CUSTOM HTTP OVERRIDES =====================
class CustomHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..connectionTimeout = const Duration(seconds: 30)
      ..idleTimeout = const Duration(seconds: 30);
  }
}

// ================= DASHBOARD PAGE =====================
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<JenisKamar> jenisKamarList = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    // Set custom HTTP client dengan timeout lebih panjang
    HttpOverrides.global = CustomHttpOverrides();
    fetchJenisKamar();
  }

  // ================= FETCH JENIS KAMAR =====================
  Future<void> fetchJenisKamar() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      print('DEBUG: fetchJenisKamar called');
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token tidak ditemukan');
      }

      final response = await http
          .get(
            Uri.parse('http://127.0.0.1:8000/api/jenis-kamar'),
            headers: {
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw Exception(
                'Request timeout.  Pastikan Laravel server berjalan.',
              );
            },
          );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          setState(() {
            jenisKamarList = (data['data'] as List)
                .map((item) => JenisKamar.fromJson(item))
                .toList();
            isLoading = false;
          });
          print('✅ Berhasil load ${jenisKamarList.length} jenis kamar');
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil data');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetchJenisKamar: $e');
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // ================= DELETE JENIS KAMAR =====================
  Future<void> deleteJenisKamar(int idJenisKamar, String jenisKasur) async {
    // Tampilkan dialog konfirmasi
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Text(
            'Apakah Anda yakin ingin menghapus jenis kamar "$jenisKasur"?\n\nData yang dihapus tidak dapat dikembalikan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    // Jika user membatalkan, return
    if (confirmed != true) return;

    // Tampilkan loading
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token tidak ditemukan');
      }

      final response = await http.delete(
        Uri.parse('http://127.0.0.1:8000/api/jenis-kamar/$idJenisKamar'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print(
        'DEBUG: DELETE status=${response.statusCode} body=${response.body}',
      );

      // Tutup loading dialog
      if (!mounted) return;
      Navigator.of(context).pop();

      if (response.statusCode == 200 || response.statusCode == 202) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          // Tampilkan snackbar sukses
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['message'] ?? 'Data berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );

          // Refresh data
          fetchJenisKamar();
        } else {
          throw Exception(data['message'] ?? 'Gagal menghapus data');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      // Tutup loading dialog jika masih ada
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }

      // Tampilkan snackbar error
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus data: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ================= BUILD ROOM IMAGE (DENGAN RETRY) =====================
  Widget _buildRoomImage(JenisKamar kamar) {
    if (kamar.urlGambar.isEmpty) {
      return _buildPlaceholder("Tidak ada gambar");
    }

    final imageUrl = "http://127.0.0.1:8000/storage/${kamar.urlGambar}";
    print('🖼️  Loading image:  $imageUrl');

    return Image.network(
      imageUrl,
      height: 180,
      width: double.infinity,
      fit: BoxFit.cover,

      // Cache dengan resolusi lebih rendah untuk performa
      cacheHeight: 360,
      cacheWidth: 640,

      // Loading builder
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          print('✅ Image loaded:  ${kamar.jenisKasur}');
          return child;
        }

        // Hitung progress
        final progress = loadingProgress.expectedTotalBytes != null
            ? loadingProgress.cumulativeBytesLoaded /
                  loadingProgress.expectedTotalBytes!
            : null;

        return Container(
          height: 180,
          color: Colors.grey[200],
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(value: progress),
                const SizedBox(height: 8),
                Text(
                  progress != null
                      ? '${(progress * 100).toStringAsFixed(0)}%'
                      : 'Loading...',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },

      // Error builder
      errorBuilder: (context, error, stackTrace) {
        print('❌ Error loading image: $imageUrl');
        print('   Error type: ${error.runtimeType}');
        print('   Error detail: $error');

        // Cek tipe error
        if (error.toString().contains('Connection closed') ||
            error.toString().contains('HttpException')) {
          // Connection timeout - tampilkan tombol retry
          return _buildRetryWidget(kamar);
        } else {
          // Error lain - tampilkan placeholder
          return _buildPlaceholder("Gambar gagal dimuat");
        }
      },
    );
  }

  // ================= BUILD PLACEHOLDER =====================
  Widget _buildPlaceholder(String message) {
    return Container(
      height: 180,
      color: Colors.grey[300],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(color: Colors.grey, fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ================= BUILD RETRY WIDGET =====================
  Widget _buildRetryWidget(JenisKamar kamar) {
    return Container(
      height: 180,
      color: Colors.grey[300],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.refresh, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          const Text(
            'Koneksi terputus',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {
              print('🔄 Retry loading image for:  ${kamar.jenisKasur}');
              // Force rebuild dengan setState
              setState(() {});
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              backgroundColor: Colors.blue,
            ),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // ================= BUILD UI =====================
  @override
  Widget build(BuildContext context) {
    return DashboardLayout(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Tombol tambah jenis kamar
            Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  backgroundColor: Colors.blue,
                ),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text(
                  "Tambah Jenis Kamar",
                  style: TextStyle(color: Colors.white),
                ),
                onPressed: () async {
                  final refresh = await showDialog(
                    context: context,
                    builder: (context) => const AddJenisKamarModal(),
                  );

                  if (refresh == true) {
                    await fetchJenisKamar();
                  }
                },
              ),
            ),

            const SizedBox(height: 20),

            // Loading, Error, atau List Kamar
            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(50),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (errorMessage != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 50,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Error: $errorMessage',
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: fetchJenisKamar,
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            else if (jenisKamarList.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(50),
                  child: Column(
                    children: [
                      Icon(Icons.hotel, size: 80, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      const Text(
                        'Tidak ada data jenis kamar',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              // List Kartu Jenis Kamar
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: jenisKamarList.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 20),
                itemBuilder: (context, index) {
                  final kamar = jenisKamarList[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          spreadRadius: 1,
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ========== IMAGE BANNER ==========
                        ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                          child: _buildRoomImage(
                            kamar,
                          ), // ← Pakai helper method
                        ),

                        // ========== KONTEN ==========
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Jenis Kasur
                              Text(
                                kamar.jenisKasur,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 8),

                              // Harga
                              Text(
                                'Rp ${kamar.hargaPermalam.toString()}/malam',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.blue[700],
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              const SizedBox(height: 8),

                              // Deskripsi
                              Text(
                                kamar.deskripsi,
                                style: const TextStyle(color: Colors.black87),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),

                              // Fasilitas
                              if (kamar.fasilitas.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: kamar.fasilitas.map((f) {
                                    return Chip(
                                      label: Text(
                                        f.namaFasilitas,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      padding: const EdgeInsets.all(4),
                                    );
                                  }).toList(),
                                ),
                              ],

                              const SizedBox(height: 16),

                              // Tombol Edit & Hapus
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () async {
                                      // Tampilkan modal edit
                                      final refresh = await showDialog(
                                        context: context,
                                        builder: (context) =>
                                            EditJenisKamarModal(
                                              idJenisKamar: kamar.idJenisKamar,
                                            ),
                                      );

                                      // Refresh jika berhasil update
                                      if (refresh == true) {
                                        await fetchJenisKamar();
                                      }
                                    },
                                    child: const Text("Edit"),
                                  ),
                                  const SizedBox(width: 10),
                                  TextButton(
                                    onPressed: () {
                                      deleteJenisKamar(
                                        kamar.idJenisKamar,
                                        kamar.jenisKasur,
                                      );
                                    },
                                    child: const Text(
                                      "Hapus",
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
