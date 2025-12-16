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

// ================= MODAL ======================
class AddJenisKamarModal extends StatefulWidget {
  const AddJenisKamarModal({super.key});

  @override
  State<AddJenisKamarModal> createState() => _AddJenisKamarModalState();
}

class _AddJenisKamarModalState extends State<AddJenisKamarModal> {
  final TextEditingController jenisKasurController = TextEditingController();
  final TextEditingController hargaController = TextEditingController();
  final TextEditingController deskripsiController = TextEditingController();

  PlatformFile? selectedImage;
  List<Fasilitas> fasilitasList = [];
  List<String> selectedFasilitasIds = [];
  bool isLoadingFasilitas = true;

  @override
  void initState() {
    super.initState();
    fetchFasilitas();
  }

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
      }
    } catch (e) {
      setState(() => isLoadingFasilitas = false);
    }
  }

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
            content: Text("Gambar berhasil dipilih"),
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

  Future submitData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Token tidak ada")));
      return;
    }

    final request = http.MultipartRequest(
      "POST",
      Uri.parse("http://127.0.0.1:8000/api/jenis-kamar"),
    );

    // HEADERS
    request.headers.addAll({
      "Accept": "application/json",
      "Authorization": "Bearer $token",
    });

    // FORM FIELDS
    request.fields["jenis_kasur"] = jenisKasurController.text;
    request.fields["harga_permalam"] = hargaController.text;
    request.fields["deskripsi"] = deskripsiController.text;

    // Kirim fasilitas sebagai indexed array agar Laravel menerima semua nilai
    for (int i = 0; i < selectedFasilitasIds.length; i++) {
      request.fields['fasilitas[$i]'] = selectedFasilitasIds[i];
    }

    // GAMBAR WAJIB ADA
    if (selectedImage != null) {
      request.files.add(
        http.MultipartFile.fromBytes(
          "url_gambar",
          selectedImage!.bytes!,
          filename: selectedImage!.name,
          contentType: MediaType("image", "jpeg"),
        ),
      );
    }

    final response = await request.send();

    final body = await response.stream.bytesToString();

    if (response.statusCode == 201 || response.statusCode == 200) {
      Navigator.pop(context, true);
    } else {
      print("❌ ERROR RESPONSE: $body"); // Debug agar tahu kenapa gagal
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Gagal tambah: $body")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Tambah Jenis Kamar"),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: jenisKasurController,
              decoration: const InputDecoration(labelText: "Jenis Kasur"),
            ),
            TextField(
              controller: hargaController,
              decoration: const InputDecoration(labelText: "Harga Per Malam"),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: deskripsiController,
              decoration: const InputDecoration(labelText: "Deskripsi"),
              maxLines: 3,
            ),

            const SizedBox(height: 20),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Pilih Fasilitas:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),

            isLoadingFasilitas
                ? const CircularProgressIndicator()
                : Column(
                    children: fasilitasList.map((f) {
                      return CheckboxListTile(
                        title: Text(f.namaFasilitas),
                        // subtitle: Text(f.iconFasilitas),
                        value: selectedFasilitasIds.contains(f.idFasilitas),
                        onChanged: (v) {
                          setState(() {
                            if (v == true) {
                              selectedFasilitasIds.add(f.idFasilitas);
                            } else {
                              selectedFasilitasIds.remove(f.idFasilitas);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),

            const SizedBox(height: 10),

            ElevatedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.image),
              label: Text(
                selectedImage == null
                    ? "Pilih Gambar"
                    : "Dipilih: ${selectedImage!.name}",
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Batal"),
        ),
        ElevatedButton(onPressed: submitData, child: const Text("Tambah")),
      ],
    );
  }
}
