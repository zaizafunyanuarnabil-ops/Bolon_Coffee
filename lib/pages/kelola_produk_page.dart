
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../database/database_helper.dart';

class KelolaProdukPage extends StatefulWidget {
  const KelolaProdukPage({super.key});

  @override
  State<KelolaProdukPage> createState() => _KelolaProdukPageState();
}

class _KelolaProdukPageState extends State<KelolaProdukPage> {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;
  final ImagePicker imagePicker = ImagePicker();

  List<Map<String, dynamic>> daftarProduk = [];
  bool sedangMemuat = true;

  final Color cokelat = const Color(0xFF795548);
  final Color krem = const Color(0xFFFAF7F2);

  @override
  void initState() {
    super.initState();

    // Mendengarkan perubahan database.
    DatabaseHelper.perubahanData.addListener(_onPerubahanData);

    muatProduk();
  }

  // Memuat ulang produk ketika database berubah.
  void _onPerubahanData() {
    if (!mounted) return;
    muatProduk();
  }

  @override
  void dispose() {
    // Menghentikan listener ketika halaman ditutup.
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);
    super.dispose();
  }

  Future<void> muatProduk() async {
    try {
      final data = await dbHelper.getProduk();

      if (!mounted) return;

      setState(() {
        daftarProduk = data;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      tampilkanPesan('Gagal mengambil data produk: $e');
    }
  }

  String formatRupiah(dynamic harga) {
    final nilai = (harga as num).toDouble();

    return 'Rp ${nilai.toStringAsFixed(0).replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    )}';
  }

  void tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  double hitungHargaDiskon(double harga, double diskon) {
    final diskonValid = diskon.clamp(0, 50);
    final potongan = (harga * diskonValid / 100).roundToDouble();

    return harga - potongan;
  }

  Future<String?> ambilFoto(ImageSource source) async {
    try {
      final XFile? foto = await imagePicker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1200,
      );

      if (foto == null) return null;

      final bytes = await foto.readAsBytes();
      return base64Encode(bytes);
    } catch (e) {
      if (mounted) {
        tampilkanPesan('Gagal mengambil foto: $e');
      }

      return null;
    }
  }

  void tampilkanFormProduk({Map<String, dynamic>? produk}) {
    final formKey = GlobalKey<FormState>();

    final kodeController = TextEditingController(
      text: produk?['kode_produk']?.toString() ?? '',
    );

    final namaController = TextEditingController(
      text: produk?['nama_produk']?.toString() ?? '',
    );

    final deskripsiController = TextEditingController(
      text: produk?['deskripsi']?.toString() ?? '',
    );

    final modalController = TextEditingController(
      text: produk?['harga_modal']?.toString() ?? '',
    );

    final hargaController = TextEditingController(
      text: produk?['harga_jual']?.toString() ?? '',
    );

    final diskonController = TextEditingController(
      text: (produk?['diskon'] ?? 0).toString(),
    );

    final stokController = TextEditingController(
      text: produk?['stok']?.toString() ?? '0',
    );

    final stokMinimumController = TextEditingController(
      text: produk?['stok_minimum']?.toString() ?? '0',
    );

    final kategoriList = [
      'Coffee',
      'Non Coffee',
      'Tea',
      'Makanan',
      'Snack',
      'Dessert',
    ];

    String kategori = kategoriList.contains(produk?['kategori'])
        ? produk!['kategori']
        : 'Coffee';

    String? gambarBase64 = produk?['gambar_url']?.toString();

    bool sedangMemilihFoto = false;
    bool sedangMenyimpan = false;
    bool dialogMasihAktif = true;

    double hargaNormal =
        double.tryParse(hargaController.text) ?? 0;

    double persentaseDiskon =
        double.tryParse(diskonController.text) ?? 0;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            void perbaruiHarga() {
              if (!dialogMasihAktif) return;

              setDialogState(() {
                hargaNormal =
                    double.tryParse(hargaController.text) ?? 0;

                persentaseDiskon =
                    double.tryParse(diskonController.text) ?? 0;
              });
            }

            Future<void> prosesAmbilFoto(
              ImageSource source,
            ) async {
              if (sedangMemilihFoto || sedangMenyimpan) return;

              setDialogState(() {
                sedangMemilihFoto = true;
              });

              final hasil = await ambilFoto(source);

              if (!dialogContext.mounted || !dialogMasihAktif) {
                return;
              }

              setDialogState(() {
                if (hasil != null) {
                  gambarBase64 = hasil;
                }

                sedangMemilihFoto = false;
              });
            }

            Widget previewFoto() {
              if (gambarBase64 == null || gambarBase64!.isEmpty) {
                return Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD7B899)
                        .withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFD7B899),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 42,
                        color: cokelat,
                      ),
                      const SizedBox(height: 8),
                      const Text('Belum ada foto produk'),
                    ],
                  ),
                );
              }

              try {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    base64Decode(gambarBase64!),
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 160,
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: Text('Foto tidak dapat ditampilkan'),
                        ),
                      );
                    },
                  ),
                );
              } catch (_) {
                return Container(
                  height: 160,
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: Text('Format foto tidak valid'),
                  ),
                );
              }
            }

            final hargaAkhir = hitungHargaDiskon(
              hargaNormal,
              persentaseDiskon,
            );

            return PopScope(
              canPop: !sedangMenyimpan && !sedangMemilihFoto,
              child: AlertDialog(
                backgroundColor: krem,
                title: Text(
                  produk == null ? 'Tambah Produk' : 'Edit Produk',
                  style: TextStyle(
                    color: cokelat,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                content: SizedBox(
                  width: 450,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          previewFoto(),
                          const SizedBox(height: 12),

                          if (sedangMemilihFoto)
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator(),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: sedangMenyimpan
                                        ? null
                                        : () => prosesAmbilFoto(
                                              ImageSource.camera,
                                            ),
                                    icon: const Icon(
                                      Icons.camera_alt_outlined,
                                    ),
                                    label: const Text('Kamera'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: sedangMenyimpan
                                        ? null
                                        : () => prosesAmbilFoto(
                                              ImageSource.gallery,
                                            ),
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                    ),
                                    label: const Text('Galeri'),
                                  ),
                                ),
                              ],
                            ),

                          if (gambarBase64 != null &&
                              gambarBase64!.isNotEmpty)
                            TextButton.icon(
                              onPressed: sedangMenyimpan ||
                                      sedangMemilihFoto
                                  ? null
                                  : () {
                                      setDialogState(() {
                                        gambarBase64 = null;
                                      });
                                    },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              label: const Text(
                                'Hapus Foto',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),

                          const SizedBox(height: 12),

                          field(kodeController, 'Kode Produk'),
                          field(namaController, 'Nama Produk'),

                          const SizedBox(height: 12),

                          DropdownButtonFormField<String>(
                            initialValue: kategori,
                            decoration: const InputDecoration(
                              labelText: 'Kategori',
                              border: OutlineInputBorder(),
                            ),
                            items: kategoriList.map((item) {
                              return DropdownMenuItem<String>(
                                value: item,
                                child: Text(item),
                              );
                            }).toList(),
                            onChanged: sedangMenyimpan
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setDialogState(() {
                                        kategori = value;
                                      });
                                    }
                                  },
                          ),

                          const SizedBox(height: 12),

                          field(
                            deskripsiController,
                            'Deskripsi Produk',
                            requiredField: false,
                          ),

                          field(
                            modalController,
                            'Harga Modal',
                            number: true,
                          ),

                          field(
                            hargaController,
                            'Harga Jual Normal',
                            number: true,
                            onChanged: (_) => perbaruiHarga(),
                          ),

                          field(
                            diskonController,
                            'Diskon Produk (%)',
                            number: true,
                            onChanged: (_) => perbaruiHarga(),
                            maxValue: 50,
                          ),

                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(top: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFD7B899),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Preview Harga Produk',
                                  style: TextStyle(
                                    color: cokelat,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Harga normal'),
                                    Text(formatRupiah(hargaNormal)),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Potongan harga'),
                                    Text(
                                      '- ${formatRupiah(hargaNormal - hargaAkhir)}',
                                      style: const TextStyle(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),
                                const Text(
                                  'Harga setelah diskon',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatRupiah(hargaAkhir),
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: persentaseDiskon > 0
                                        ? Colors.green.shade700
                                        : cokelat,
                                  ),
                                ),
                                if (persentaseDiskon > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      'Diskon ${persentaseDiskon.toStringAsFixed(0)}% aktif',
                                      style: TextStyle(
                                        color: Colors.green.shade700,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          field(
                            stokController,
                            'Stok Produk',
                            number: true,
                            integerOnly: true,
                          ),

                          field(
                            stokMinimumController,
                            'Stok Minimum',
                            number: true,
                            integerOnly: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: sedangMenyimpan || sedangMemilihFoto
                        ? null
                        : () {
                            Navigator.of(dialogContext).pop();
                          },
                    child: const Text('Batal'),
                  ),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cokelat,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: sedangMenyimpan || sedangMemilihFoto
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            final hargaModal =
                                double.tryParse(modalController.text) ?? 0;

                            final hargaJual =
                                double.tryParse(hargaController.text) ?? 0;

                            final diskon =
                                double.tryParse(diskonController.text) ?? 0;

                            final stok =
                                int.tryParse(stokController.text) ?? 0;

                            final stokMinimum =
                                int.tryParse(stokMinimumController.text) ?? 0;

                            if (diskon > 50) {
                              tampilkanPesan(
                                'Diskon maksimal adalah 50%.',
                              );
                              return;
                            }

                            final data = {
                              'kode_produk': kodeController.text.trim(),
                              'nama_produk': namaController.text.trim(),
                              'kategori': kategori,
                              'deskripsi': deskripsiController.text.trim(),
                              'harga_modal': hargaModal,
                              'harga_jual': hargaJual,
                              'diskon': diskon,
                              'stok': stok,
                              'stok_minimum': stokMinimum,
                              'gambar_url': gambarBase64,
                              'aktif': 1,
                              'updated_at':
                                  DateTime.now().toIso8601String(),
                            };

                            setDialogState(() {
                              sedangMenyimpan = true;
                            });

                            try {
                              if (produk == null) {
                                await dbHelper.insertProduk(data);
                              } else {
                                await dbHelper.updateProduk(
                                  produk['id'] as int,
                                  data,
                                );
                              }

                              if (!dialogContext.mounted) return;

                              Navigator.of(dialogContext).pop();

                              if (!mounted) return;

                              tampilkanPesan(
                                produk == null
                                    ? 'Produk berhasil ditambahkan!'
                                    : 'Produk berhasil diperbarui!',
                              );

                              // Daftar diperbarui oleh listener perubahanData.
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                sedangMenyimpan = false;
                              });

                              tampilkanPesan(
                                'Gagal menyimpan produk: $e',
                              );
                            }
                          },
                    child: sedangMenyimpan
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      dialogMasihAktif = false;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        kodeController.dispose();
        namaController.dispose();
        deskripsiController.dispose();
        modalController.dispose();
        hargaController.dispose();
        diskonController.dispose();
        stokController.dispose();
        stokMinimumController.dispose();
      });
    });
  }

  Widget field(
    TextEditingController controller,
    String label, {
    bool number = false,
    bool integerOnly = false,
    bool requiredField = true,
    double? maxValue,
    ValueChanged<String>? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixText: label == 'Diskon Produk (%)' ? '%' : null,
        ),
        validator: (value) {
          if (!requiredField &&
              (value == null || value.trim().isEmpty)) {
            return null;
          }

          if (value == null || value.trim().isEmpty) {
            return '$label wajib diisi';
          }

          if (number) {
            final angka = integerOnly
                ? int.tryParse(value)
                : double.tryParse(value);

            if (angka == null || angka < 0) {
              return 'Masukkan angka yang valid';
            }

            if (maxValue != null && angka > maxValue) {
              return 'Maksimal ${maxValue.toStringAsFixed(0)}%';
            }
          }

          return null;
        },
      ),
    );
  }

  Future<void> hapusProduk(
    Map<String, dynamic> produk,
  ) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Produk'),
          content: Text(
            'Apakah kamu yakin ingin menghapus ${produk['nama_produk']}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (konfirmasi == true) {
      try {
        await dbHelper.deleteProduk(produk['id'] as int);

        if (!mounted) return;

        tampilkanPesan('Produk berhasil dihapus.');

        // Daftar diperbarui oleh listener perubahanData.
      } catch (e) {
        if (!mounted) return;

        tampilkanPesan('Gagal menghapus produk: $e');
      }
    }
  }

  Widget gambarProduk(Map<String, dynamic> produk) {
    final gambar = produk['gambar_url']?.toString();

    if (gambar == null || gambar.isEmpty) {
      return CircleAvatar(
        radius: 28,
        backgroundColor: const Color(0xFFD7B899),
        child: Icon(
          Icons.coffee,
          color: cokelat,
          size: 28,
        ),
      );
    }

    try {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          base64Decode(gambar),
          width: 58,
          height: 58,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return CircleAvatar(
              backgroundColor: const Color(0xFFD7B899),
              child: Icon(
                Icons.coffee,
                color: cokelat,
              ),
            );
          },
        ),
      );
    } catch (_) {
      return CircleAvatar(
        backgroundColor: const Color(0xFFD7B899),
        child: Icon(
          Icons.coffee,
          color: cokelat,
        ),
      );
    }
  }

  Widget kartuProduk(Map<String, dynamic> produk) {
    final hargaNormal =
        (produk['harga_jual'] as num).toDouble();

    final diskon =
        (produk['diskon'] as num?)?.toDouble() ?? 0;

    final hargaAkhir =
        hitungHargaDiskon(hargaNormal, diskon);

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                gambarProduk(produk),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        produk['nama_produk'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${produk['kode_produk']} • ${produk['kategori']}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      tampilkanFormProduk(produk: produk);
                    } else if (value == 'hapus') {
                      hapusProduk(produk);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit Produk'),
                    ),
                    PopupMenuItem(
                      value: 'hapus',
                      child: Text('Hapus Produk'),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Harga Jual',
                      style: TextStyle(color: Colors.grey),
                    ),
                    if (diskon > 0) ...[
                      Text(
                        formatRupiah(hargaNormal),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      Text(
                        formatRupiah(hargaAkhir),
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Diskon ${diskon.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ] else
                      Text(
                        formatRupiah(hargaNormal),
                        style: TextStyle(
                          color: cokelat,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Stok Tersedia',
                      style: TextStyle(color: Colors.grey),
                    ),
                    Text(
                      '${produk['stok']} item',
                      style: TextStyle(
                        color: (produk['stok'] as int) <=
                                (produk['stok_minimum'] as int)
                            ? Colors.red
                            : Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: krem,
      appBar: AppBar(
        backgroundColor: cokelat,
        foregroundColor: Colors.white,
        title: const Text(
          'Kelola Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: muatProduk,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
          ),
        ],
      ),
      body: sedangMemuat
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : daftarProduk.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.coffee_outlined,
                        size: 65,
                        color: Colors.brown,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum ada produk',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Tambahkan menu BOLON COFFEE kamu.',
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: muatProduk,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: daftarProduk.length,
                    itemBuilder: (context, index) {
                      return kartuProduk(daftarProduk[index]);
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => tampilkanFormProduk(),
        backgroundColor: cokelat,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
    );
  }
}
