
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/database_helper.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState
    extends State<RiwayatTransaksiPage> {
  final DatabaseHelper db = DatabaseHelper.instance;

  late Future<List<Map<String, dynamic>>> futureTransaksi;

  final TextEditingController searchController =
      TextEditingController();

  String pencarian = '';

  final formatRupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();

    muatTransaksi();

    DatabaseHelper.perubahanData.addListener(
      _onPerubahanData,
    );
  }

  // =========================
  // SINKRONISASI OTOMATIS
  // =========================

  void _onPerubahanData() {
    if (!mounted) return;

    setState(() {
      muatTransaksi();
    });
  }

  @override
  void dispose() {
    DatabaseHelper.perubahanData.removeListener(
      _onPerubahanData,
    );

    searchController.dispose();

    super.dispose();
  }

  // =========================
  // MEMUAT TRANSAKSI
  // =========================

  void muatTransaksi() {
    futureTransaksi = db.getTransaksi();
  }

  Future<void> refreshData() async {
    setState(() {
      muatTransaksi();
    });

    await futureTransaksi;
  }

  // =========================
  // FORMAT TANGGAL
  // =========================

  String formatTanggal(String? tanggal) {
    if (tanggal == null || tanggal.isEmpty) {
      return '-';
    }

    try {
      final date = DateTime.parse(tanggal);

      return DateFormat(
        'dd MMM yyyy, HH:mm',
        'id_ID',
      ).format(date);
    } catch (e) {
      return tanggal;
    }
  }

  // =========================
  // DETAIL TRANSAKSI
  // =========================

  void tampilkanDetail(
    Map<String, dynamic> transaksi,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DetailTransaksiSheet(
          transaksi: transaksi,
          formatRupiah: formatRupiah,
          formatTanggal: formatTanggal,
        );
      },
    );
  }

  // =========================
  // TAMPILAN UTAMA
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F0),

      appBar: AppBar(
        backgroundColor: const Color(0xFF4B3028),
        foregroundColor: Colors.white,
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: refreshData,
            tooltip: 'Muat ulang',
          ),
        ],
      ),

      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: futureTransaksi,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF4B3028),
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal memuat transaksi: ${snapshot.error}',
              ),
            );
          }

          final semuaTransaksi =
              snapshot.data ?? [];

          final kataKunci = pencarian.toLowerCase().trim();

          final daftarTransaksi =
              semuaTransaksi.where((item) {
            final nomor =
                (item['nomor_faktur'] ?? '')
                    .toString()
                    .toLowerCase();

            final kasir =
                (item['nama_karyawan'] ?? '')
                    .toString()
                    .toLowerCase();

            return nomor.contains(kataKunci) ||
                kasir.contains(kataKunci);
          }).toList();

          final totalOmzet =
              semuaTransaksi.fold<double>(
            0,
            (total, item) {
              if (item['status'] == 'Selesai') {
                return total +
                    (item['total'] as num).toDouble();
              }

              return total;
            },
          );

          final jumlahTransaksi =
              semuaTransaksi
                  .where(
                    (item) => item['status'] == 'Selesai',
                  )
                  .length;

          return RefreshIndicator(
            onRefresh: refreshData,
            color: const Color(0xFF4B3028),

            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // RINGKASAN PENJUALAN

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4B3028),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Omzet Keseluruhan',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        formatRupiah.format(totalOmzet),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long,
                            color: Colors.white,
                          ),

                          const SizedBox(width: 8),

                          Text(
                            '$jumlahTransaksi Transaksi Selesai',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // JUDUL

                const Text(
                  'Daftar Transaksi',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4B3028),
                  ),
                ),

                const SizedBox(height: 12),

                // PENCARIAN

                TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      pencarian = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText:
                        'Cari nomor faktur atau kasir...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // DAFTAR TRANSAKSI

                if (daftarTransaksi.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.receipt_long,
                          size: 55,
                          color: Colors.grey,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          kataKunci.isEmpty
                              ? 'Belum ada transaksi'
                              : 'Transaksi tidak ditemukan',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Text(
                          kataKunci.isEmpty
                              ? 'Transaksi yang berhasil akan muncul di sini.'
                              : 'Coba gunakan nomor faktur atau nama kasir lainnya.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...daftarTransaksi.map((item) {
                    final total =
                        (item['total'] as num).toDouble();

                    final status =
                        item['status']?.toString() ?? '-';

                    final selesai = status == 'Selesai';

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(
                        bottom: 12,
                      ),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(14),
                      ),

                      child: InkWell(
                        borderRadius:
                            BorderRadius.circular(14),
                        onTap: () =>
                            tampilkanDetail(item),

                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.receipt,
                                    color: Color(0xFF8B5E45),
                                  ),

                                  const SizedBox(width: 8),

                                  Expanded(
                                    child: Text(
                                      '${item['nomor_faktur']}',
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),

                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selesai
                                          ? const Color(0xFFE6F4EA)
                                          : Colors.orange.shade50,
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        color: selesai
                                            ? Colors.green
                                            : Colors.orange.shade800,
                                        fontSize: 11,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text(
                                formatTanggal(
                                  item['tanggal_transaksi']
                                      ?.toString(),
                                ),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),

                              const SizedBox(height: 8),

                              Text(
                                'Kasir: ${item['nama_karyawan'] ?? 'Tidak diketahui'}',
                                style: const TextStyle(
                                  fontSize: 13,
                                ),
                              ),

                              const Divider(height: 22),

                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Pembayaran',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13,
                                    ),
                                  ),

                                  Text(
                                    formatRupiah.format(total),
                                    style: const TextStyle(
                                      color: Color(0xFF4B3028),
                                      fontSize: 17,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 8),

                              const Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Lihat Detail →',
                                  style: TextStyle(
                                    color: Color(0xFF8B5E45),
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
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

// ========================================
// DETAIL TRANSAKSI
// ========================================

class DetailTransaksiSheet extends StatelessWidget {
  final Map<String, dynamic> transaksi;
  final NumberFormat formatRupiah;
  final String Function(String?) formatTanggal;

  const DetailTransaksiSheet({
    super.key,
    required this.transaksi,
    required this.formatRupiah,
    required this.formatTanggal,
  });

  @override
  Widget build(BuildContext context) {
    final id = transaksi['id'] as int;

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DatabaseHelper.instance.getDetailTransaksi(id),

      builder: (context, snapshot) {
        return Container(
          height:
              MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(22),

          decoration: const BoxDecoration(
            color: Color(0xFFF8F5F0),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Detail Transaksi',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4B3028),
                ),
              ),

              const SizedBox(height: 15),

              Text(
                'Invoice: ${transaksi['nomor_faktur']}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'Tanggal: ${formatTanggal(transaksi['tanggal_transaksi']?.toString())}',
              ),

              const SizedBox(height: 5),

              Text(
                'Kasir: ${transaksi['nama_karyawan'] ?? 'Tidak diketahui'}',
              ),

              const SizedBox(height: 5),

              Text(
                'Metode: ${transaksi['metode_pembayaran']}',
              ),

              const Divider(height: 25),

              const Text(
                'Produk yang Dibeli',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              Expanded(
                child: snapshot.connectionState ==
                        ConnectionState.waiting
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : snapshot.hasError
                        ? const Center(
                            child: Text(
                              'Gagal memuat detail.',
                            ),
                          )
                        : ListView(
                            children: (snapshot.data ?? [])
                                .map((item) {
                              final harga =
                                  (item['harga'] as num)
                                      .toDouble();

                              final subtotal =
                                  (item['subtotal'] as num)
                                      .toDouble();

                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),

                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${item['nama_produk']}',
                                            style: const TextStyle(
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),

                                          const SizedBox(height: 4),

                                          Text(
                                            '${item['kuantitas']} x ${formatRupiah.format(harga)}',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    Text(
                                      formatRupiah.format(subtotal),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
              ),

              const Divider(),

              _barisTotal(
                'Subtotal',
                formatRupiah.format(transaksi['subtotal']),
              ),

              _barisTotal(
                'Diskon',
                formatRupiah.format(transaksi['diskon']),
              ),

              _barisTotal(
                'Total',
                formatRupiah.format(transaksi['total']),
                tebal: true,
              ),

              _barisTotal(
                'Nominal Bayar',
                formatRupiah.format(transaksi['nominal_bayar']),
              ),

              _barisTotal(
                'Kembalian',
                formatRupiah.format(transaksi['kembalian']),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () =>
                      Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF4B3028),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(14),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================
  // BARIS TOTAL
  // =========================

  Widget _barisTotal(
    String judul,
    String nilai, {
    bool tebal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),

      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Text(
            judul,
            style: TextStyle(
              fontWeight: tebal
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),

          Text(
            nilai,
            style: TextStyle(
              fontWeight: tebal
                  ? FontWeight.bold
                  : FontWeight.normal,
              color: tebal
                  ? const Color(0xFF4B3028)
                  : Colors.black,
              fontSize: tebal ? 17 : 14,
            ),
          ),
        ],
      ),
    );
  }
}
