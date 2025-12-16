import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ================= MODEL =====================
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

class JenisKamarDetail {
  final int idJenisKamar;
  final String jenisKasur;
  final int hargaPermalam;
  final String deskripsi;
  final String urlGambar;
  final List<Fasilitas> fasilitas;

  JenisKamarDetail({
    required this.idJenisKamar,
    required this.jenisKasur,
    required this.hargaPermalam,
    required this.deskripsi,
    required this.urlGambar,
    required this.fasilitas,
  });

  factory JenisKamarDetail.fromJson(Map<String, dynamic> json) {
    return JenisKamarDetail(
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

// ================= MODAL ======================
class EditJenisKamarModal extends StatefulWidget {
  final int idJenisKamar;

  const EditJenisKamarModal({super.key, required this.idJenisKamar});

  @override
  State<EditJenisKamarModal> createState() => _EditJenisKamarModalState();
}

class _EditJenisKamarModalState extends State<EditJenisKamarModal> {
  final TextEditingController jenisKasurController = TextEditingController();
  final TextEditingController hargaController = TextEditingController();
  final TextEditingController deskripsiController = TextEditingController();

  PlatformFile? selectedImage;
  String? existingImageUrl;
  List<Fasilitas> fasilitasList = [];
  List<String> selectedFasilitasIds = [];
  bool isLoadingFasilitas = true;
  bool isLoadingDetail = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchFasilitas();
    fetchJenisKamarDetail();
  }

  @override
  void dispose() {
    jenisKasurController.dispose();
    hargaController.dispose();
    deskripsiController.dispose();
    super.dispose();
  }

  // ================= FETCH DETAIL JENIS KAMAR =====================
  Future<void> fetchJenisKamarDetail() async {
    setState(() {
      isLoadingDetail = true;
      errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception('Token tidak ditemukan');
      }

      final response = await http.get(
        Uri.parse(
          'http://127.0.0.1:8000/api/jenis-kamar/${widget.idJenisKamar}',
        ),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      print('DEBUG: GET detail status=${response.statusCode}');
      print('DEBUG: GET detail body=${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == true) {
          final detail = JenisKamarDetail.fromJson(data['data']);

          setState(() {
            jenisKasurController.text = detail.jenisKasur;
            hargaController.text = detail.hargaPermalam.toString();
            deskripsiController.text = detail.deskripsi;
            existingImageUrl = detail.urlGambar;

            // Set selected fasilitas from detail
            selectedFasilitasIds = detail.fasilitas
                .map((f) => f.idFasilitas)
                .toList();

            isLoadingDetail = false;
          });

          print('✅ Detail loaded:  ${detail.jenisKasur}');
        } else {
          throw Exception(data['message'] ?? 'Gagal mengambil detail');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetchJenisKamarDetail: $e');
      setState(() {
        errorMessage = e.toString();
        isLoadingDetail = false;
      });
    }
  }

  // ================= FETCH FASILITAS =====================
  Future<void> fetchFasilitas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) return;

      final response = await http.get(
        Uri.parse('http://127.0.0.1:8000/api/fasilitas'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          fasilitasList = (data['data'] as List)
              .map((e) => Fasilitas.fromJson(e))
              .toList();
          isLoadingFasilitas = false;
        });

        print('✅ Fasilitas loaded: ${fasilitasList.length}');
      }
    } catch (e) {
      print('❌ Error fetchFasilitas: $e');
      setState(() => isLoadingFasilitas = false);
    }
  }

  // ================= PICK IMAGE =====================
  Future pickImage() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );

      if (result != null) {
        setState(() {
          selectedImage = result.files.first;
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gambar baru berhasil dipilih"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal pilih gambar: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ================= SUBMIT UPDATE =====================
  Future submitUpdate() async {
    // Validasi input
    if (jenisKasurController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Jenis kasur tidak boleh kosong"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (hargaController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Harga tidak boleh kosong"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      if (token == null) {
        throw Exception("Token tidak ada");
      }

      // ⚠️ PENTING: Gunakan POST dengan _method=PUT untuk multipart/form-data
      final request = http.MultipartRequest(
        "POST", // ← Ubah dari PUT ke POST
        Uri.parse(
          "http://127.0.0.1:8000/api/jenis-kamar/${widget.idJenisKamar}",
        ),
      );

      // HEADERS
      request.headers.addAll({
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      });

      // ⚠️ PENTING: Tambahkan _method=PUT untuk Laravel
      request.fields["_method"] = "PUT";

      // FORM FIELDS
      request.fields["jenis_kasur"] = jenisKasurController.text;
      request.fields["harga_permalam"] = hargaController.text;
      request.fields["deskripsi"] = deskripsiController.text;

      // Kirim fasilitas sebagai indexed array
      for (int i = 0; i < selectedFasilitasIds.length; i++) {
        request.fields['fasilitas[$i]'] = selectedFasilitasIds[i];
      }

      // GAMBAR (jika dipilih gambar baru)
      if (selectedImage != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            "url_gambar",
            selectedImage!.bytes!,
            filename: selectedImage!.name,
            contentType: MediaType("image", "jpeg"),
          ),
        );
        print('📤 Uploading new image:  ${selectedImage!.name}');
      } else {
        print('📤 No new image, keeping existing image');
      }

      print('📤 Sending POST request with _method=PUT...');
      print('   Fields: ${request.fields}');

      final response = await request.send();
      final body = await response.stream.bytesToString();

      // Close loading dialog
      if (mounted) Navigator.pop(context);

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body:  $body');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Data berhasil diupdate"),
            backgroundColor: Colors.green,
          ),
        );

        // Tutup modal dengan mengembalikan true untuk refresh
        Navigator.pop(context, true);
      } else {
        throw Exception("Gagal update: $body");
      }
    } catch (e) {
      print("❌ ERROR:  $e");

      // Close loading dialog if still open
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.pop(context);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal update: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ================= BUILD UI =====================
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Edit Jenis Kamar"),
      content: isLoadingDetail
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          : errorMessage != null
          ? SizedBox(
              height: 200,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 50),
                    const SizedBox(height: 10),
                    Text(
                      'Error: $errorMessage',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              child: SizedBox(
                width: MediaQuery.of(context).size.width * 0.8,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ========== JENIS KASUR ==========
                    TextField(
                      controller: jenisKasurController,
                      decoration: const InputDecoration(
                        labelText: "Jenis Kasur",
                      ),
                    ),

                    // ========== HARGA ==========
                    TextField(
                      controller: hargaController,
                      decoration: const InputDecoration(
                        labelText: "Harga Per Malam",
                      ),
                      keyboardType: TextInputType.number,
                    ),

                    // ========== DESKRIPSI ==========
                    TextField(
                      controller: deskripsiController,
                      decoration: const InputDecoration(labelText: "Deskripsi"),
                      maxLines: 3,
                    ),

                    const SizedBox(height: 20),

                    // ========== FASILITAS ==========
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Pilih Fasilitas:",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),

                    isLoadingFasilitas
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(),
                          )
                        : Column(
                            children: fasilitasList.map((f) {
                              return CheckboxListTile(
                                title: Text(f.namaFasilitas),
                                // subtitle: Text(f.iconFasilitas),
                                value: selectedFasilitasIds.contains(
                                  f.idFasilitas,
                                ),
                                onChanged: (v) {
                                  setState(() {
                                    if (v == true) {
                                      selectedFasilitasIds.add(f.idFasilitas);
                                    } else {
                                      selectedFasilitasIds.remove(
                                        f.idFasilitas,
                                      );
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),

                    const SizedBox(height: 10),

                    // ========== GAMBAR EXISTING ==========
                    if (existingImageUrl != null &&
                        existingImageUrl!.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Gambar Saat Ini:",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              "http://127.0.0.1:8000/storage/$existingImageUrl",
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 150,
                                  color: Colors.grey[300],
                                  child: const Center(
                                    child: Icon(
                                      Icons.broken_image,
                                      size: 50,
                                      color: Colors.grey,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),

                    // ========== PILIH GAMBAR BARU ==========
                    ElevatedButton.icon(
                      onPressed: pickImage,
                      icon: const Icon(Icons.image),
                      label: Text(
                        selectedImage == null
                            ? "Pilih Gambar Baru (Opsional)"
                            : "✓ Dipilih:  ${selectedImage!.name}",
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Batal"),
        ),
        ElevatedButton(
          onPressed: isLoadingDetail ? null : submitUpdate,
          child: const Text("Update"),
        ),
      ],
    );
  }
}
