

import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class KelolaProdukPage extends StatefulWidget {
  const KelolaProdukPage({super.key});

  @override
  State<KelolaProdukPage> createState() => _KelolaProdukPageState();
}

class _KelolaProdukPageState extends State<KelolaProdukPage> {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  List<Map<String, dynamic>> daftarProduk = [];
  bool sedangMemuat = true;

  final Color cokelat = const Color(0xFF795548);
  final Color krem = const Color(0xFFFAF7F2);

  @override
  void initState() {
    super.initState();
    muatProduk();
  }

  // Mengambil data produk dari database.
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  // Form tambah dan edit produk.
  void tampilkanFormProduk({Map<String, dynamic>? produk}) {
    final formKey = GlobalKey<FormState>();

    final kodeController = TextEditingController(
      text: produk?['kode_produk'] ?? '',
    );

    final namaController = TextEditingController(
      text: produk?['nama_produk'] ?? '',
    );

    final deskripsiController = TextEditingController(
      text: produk?['deskripsi'] ?? '',
    );

    final modalController = TextEditingController(
      text: produk?['harga_modal']?.toString() ?? '',
    );

    final hargaController = TextEditingController(
      text: produk?['harga_jual']?.toString() ?? '',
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

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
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
                          onChanged: (value) {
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
                          'Harga Jual',
                          number: true,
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
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    kodeController.dispose();
                    namaController.dispose();
                    deskripsiController.dispose();
                    modalController.dispose();
                    hargaController.dispose();
                    stokController.dispose();
                    stokMinimumController.dispose();
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cokelat,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;

                    final hargaModal =
                        double.tryParse(modalController.text) ?? 0;

                    final hargaJual =
                        double.tryParse(hargaController.text) ?? 0;

                    final stok =
                        int.tryParse(stokController.text) ?? 0;

                    final stokMinimum =
                        int.tryParse(stokMinimumController.text) ?? 0;

                    final data = {
                      'kode_produk': kodeController.text.trim(),
                      'nama_produk': namaController.text.trim(),
                      'kategori': kategori,
                      'deskripsi': deskripsiController.text.trim(),
                      'harga_modal': hargaModal,
                      'harga_jual': hargaJual,
                      'stok': stok,
                      'stok_minimum': stokMinimum,
                      'aktif': 1,
                      'updated_at': DateTime.now().toIso8601String(),
                    };

                    try {
                      if (produk == null) {
                        await dbHelper.insertProduk(data);
                      } else {
                        await dbHelper.updateProduk(
                          produk['id'] as int,
                          data,
                        );
                      }

                      // Pastikan dialog masih aktif sebelum ditutup.
                      if (!dialogContext.mounted) return;

                      Navigator.pop(dialogContext);

                      // Pastikan halaman masih aktif sebelum memakai context.
                      if (!mounted) return;

                      tampilkanPesan(
                        produk == null
                            ? 'Produk berhasil ditambahkan!'
                            : 'Produk berhasil diperbarui!',
                      );

                      await muatProduk();
                    } catch (e) {
                      if (!mounted) return;

                      tampilkanPesan(
                        'Gagal menyimpan produk. Pastikan kode produk tidak sama.',
                      );
                    } finally {
                      kodeController.dispose();
                      namaController.dispose();
                      deskripsiController.dispose();
                      modalController.dispose();
                      hargaController.dispose();
                      stokController.dispose();
                      stokMinimumController.dispose();
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Komponen input form.
  Widget field(
    TextEditingController controller,
    String label, {
    bool number = false,
    bool integerOnly = false,
    bool requiredField = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          if (!requiredField && (value == null || value.trim().isEmpty)) {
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
          }

          return null;
        },
      ),
    );
  }

  // Konfirmasi penghapusan produk.
  Future<void> hapusProduk(Map<String, dynamic> produk) async {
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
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
        await muatProduk();
      } catch (e) {
        if (!mounted) return;

        tampilkanPesan('Gagal menghapus produk: $e');
      }
    }
  }

  // Tampilan kartu produk.
  Widget kartuProduk(Map<String, dynamic> produk) {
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
                CircleAvatar(
                  backgroundColor: const Color(0xFFD7B899),
                  child: Icon(Icons.coffee, color: cokelat),
                ),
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
                    Text(
                      formatRupiah(produk['harga_jual']),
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
          ? const Center(child: CircularProgressIndicator())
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
                      Text('Tambahkan menu BOLON COFFEE kamu.'),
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
