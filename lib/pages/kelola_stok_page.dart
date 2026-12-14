
import 'package:flutter/material.dart';

import '../database/database_helper.dart';

class KelolaStokPage extends StatefulWidget {
  const KelolaStokPage({super.key});

  @override
  State<KelolaStokPage> createState() => _KelolaStokPageState();
}

class _KelolaStokPageState extends State<KelolaStokPage> {
  final DatabaseHelper _db = DatabaseHelper.instance;

  late Future<List<Map<String, dynamic>>> _produkFuture;

  final Color cokelat = const Color(0xFF795548);
  final Color krem = const Color(0xFFFAF7F2);

  @override
  void initState() {
    super.initState();

    // Mendengarkan perubahan data dari database.
    DatabaseHelper.perubahanData.addListener(_onPerubahanData);

    _muatProduk();
  }

  // Dipanggil setiap ada perubahan data database.
  void _onPerubahanData() {
    if (!mounted) return;

    setState(() {
      _muatProduk();
    });
  }

  void _muatProduk() {
    _produkFuture = _db.getProduk();
  }

  @override
  void dispose() {
    // Menghentikan listener ketika halaman ditutup.
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);

    super.dispose();
  }

  String _formatRupiah(dynamic angka) {
    final nilai = (angka as num).toInt();
    final teks = nilai.toString();

    final hasil = teks.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $hasil';
  }

  Future<void> _refresh() async {
    setState(() {
      _muatProduk();
    });

    await _produkFuture;
  }

  Future<void> _dialogUbahStok(
    Map<String, dynamic> produk,
  ) async {
    final jumlahController = TextEditingController();
    final catatanController = TextEditingController();

    String jenis = 'Masuk';

    final hasil = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: krem,
              title: Text(
                'Ubah Stok Produk',
                style: TextStyle(
                  color: cokelat,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produk['nama_produk'].toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Stok saat ini: ${produk['stok']} item',
                    ),
                    const SizedBox(height: 18),

                    const Text('Jenis Perubahan Stok'),
                    const SizedBox(height: 8),

                    DropdownButtonFormField<String>(
                      initialValue: jenis,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Masuk',
                          child: Text('Stok Masuk'),
                        ),
                        DropdownMenuItem(
                          value: 'Keluar',
                          child: Text('Stok Keluar'),
                        ),
                        DropdownMenuItem(
                          value: 'Penyesuaian',
                          child: Text('Penyesuaian Stok'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            jenis = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    Text(
                      jenis == 'Penyesuaian'
                          ? 'Jumlah Stok Akhir'
                          : 'Jumlah Stok',
                    ),
                    const SizedBox(height: 8),

                    TextField(
                      controller: jumlahController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: jenis == 'Penyesuaian'
                            ? 'Masukkan stok akhir'
                            : 'Masukkan jumlah stok',
                        border: const OutlineInputBorder(),
                        suffixText: 'item',
                      ),
                    ),

                    const SizedBox(height: 16),

                    const Text('Catatan (Opsional)'),
                    const SizedBox(height: 8),

                    TextField(
                      controller: catatanController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Pembelian bahan baku',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cokelat,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    final jumlah = int.tryParse(
                      jumlahController.text.trim(),
                    );

                    if (jumlah == null ||
                        (jenis == 'Penyesuaian'
                            ? jumlah < 0
                            : jumlah <= 0)) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Masukkan jumlah stok yang valid.',
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'jenis': jenis,
                      'jumlah': jumlah,
                      'catatan': catatanController.text.trim(),
                    });
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    jumlahController.dispose();
    catatanController.dispose();

    if (hasil == null || !mounted) return;

    try {
      await _db.ubahStok(
        idProduk: produk['id'] as int,
        jumlah: hasil['jumlah'] as int,
        jenis: hasil['jenis'] as String,
        catatan: (hasil['catatan'] as String).isEmpty
            ? null
            : hasil['catatan'] as String,
      );

      if (!mounted) return;

      // Data akan dimuat otomatis melalui perubahanData.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok produk berhasil diperbarui!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah stok: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: krem,
      appBar: AppBar(
        backgroundColor: cokelat,
        foregroundColor: Colors.white,
        title: const Text(
          'Kelola Stok',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _produkFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final produkList = snapshot.data ?? [];

          if (produkList.isEmpty) {
            return const Center(
              child: Text('Belum ada produk.'),
            );
          }

          final stokRendah = produkList.where((produk) {
            final stok = produk['stok'] as int;
            final minimum = produk['stok_minimum'] as int;
            return stok <= minimum;
          }).length;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: cokelat,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ringkasan Persediaan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${produkList.length} Produk Terdaftar',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '$stokRendah produk perlu diperhatikan stoknya',
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Daftar Stok Produk',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4E342E),
                  ),
                ),

                const SizedBox(height: 12),

                ...produkList.map((produk) {
                  final stok = produk['stok'] as int;
                  final minimum = produk['stok_minimum'] as int;
                  final rendah = stok <= minimum;

                  return Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFFD7B899),
                                child: Icon(
                                  Icons.coffee,
                                  color: cokelat,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      produk['nama_produk'].toString(),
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
                              Icon(
                                rendah
                                    ? Icons.warning_amber_rounded
                                    : Icons.check_circle_outline,
                                color: rendah ? Colors.red : Colors.green,
                              ),
                            ],
                          ),

                          const Divider(height: 24),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Stok Tersedia',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  Text(
                                    '$stok item',
                                    style: TextStyle(
                                      color: rendah ? Colors.red : cokelat,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Harga Jual',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                  Text(
                                    _formatRupiah(produk['harga_jual']),
                                    style: TextStyle(
                                      color: cokelat,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Text(
                            'Stok minimum: $minimum item',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),

                          const SizedBox(height: 14),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => _dialogUbahStok(produk),
                              icon: const Icon(Icons.edit),
                              label: const Text('Ubah Stok'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cokelat,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
