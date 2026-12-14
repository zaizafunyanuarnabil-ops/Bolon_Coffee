
import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import 'splash_login_page.dart';
import 'kelola_produk_page.dart';
import 'kelola_stok_page.dart';
import 'transaksi_kasir_page.dart';
import 'riwayat_transaksi_page.dart';
import 'kelola_member_page.dart';
import 'laporan_penjualan_page.dart';

class DashboardPage extends StatefulWidget {
  final String role;

  const DashboardPage({
    super.key,
    required this.role,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);
  static const Color lightBrown = Color(0xFFD7B899);

  bool _loading = true;

  double omzetHariIni = 0;
  double omzetMingguIni = 0;
  double omzetBulanIni = 0;

  int jumlahTransaksi = 0;
  int jumlahProduk = 0;

  List<Map<String, dynamic>> produkTerlaris = [];
  List<double> penjualanMingguan = [];

  @override
  void initState() {
    super.initState();

    // MENDENGARKAN PERUBAHAN DATA DATABASE
    DatabaseHelper.perubahanData.addListener(_onPerubahanData);

    _muatData();
  }

  // MEMUAT ULANG DASHBOARD SAAT DATABASE BERUBAH
  void _onPerubahanData() {
    if (!mounted) return;

    _muatData();
  }

  @override
  void dispose() {
    // MELEPAS LISTENER AGAR TIDAK TERJADI MEMORY LEAK
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);

    super.dispose();
  }

  // HAK AKSES BERDASARKAN PERAN
  bool _aksesMenu(String menu) {
    switch (widget.role) {
      case 'Admin':
        return true;

      case 'Kasir':
        return [
          'Transaksi Kasir',
          'Riwayat Transaksi',
          'Kelola Member',
        ].contains(menu);

      case 'Manajer':
        return [
          'Kelola Produk',
          'Kelola Stok',
          'Riwayat Transaksi',
          'Laporan Penjualan',
        ].contains(menu);

      default:
        return false;
    }
  }

  // LOGOUT
  Future<void> _konfirmasiLogout() async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cream,
          title: const Text(
            'Logout',
            style: TextStyle(
              color: darkBrown,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari akun ini?',
            style: TextStyle(color: darkBrown),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Batal',
                style: TextStyle(color: brown),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (hasil == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const SplashLoginPage(
            showSplash: false,
          ),
        ),
        (route) => false,
      );
    }
  }

  String _rupiah(num angka) {
    final nilai = angka.round().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$hasil';
  }

  double _angka(dynamic nilai) {
    if (nilai is num) return nilai.toDouble();
    return double.tryParse(nilai.toString()) ?? 0;
  }

  // MEMUAT DATA DASHBOARD
  Future<void> _muatData() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final db = DatabaseHelper.instance;

      final ringkasan = await db.getRingkasanHariIni();
      final transaksi = await db.getTransaksi();

      final sekarang = DateTime.now();

      final hariIni = DateTime(
        sekarang.year,
        sekarang.month,
        sekarang.day,
      );

      final awalMinggu = hariIni.subtract(
        const Duration(days: 6),
      );

      final daftarTransaksiSelesai = transaksi.where((item) {
        return item['status'] == 'Selesai';
      }).toList();

      double totalHari = 0;
      double totalMinggu = 0;
      double totalBulan = 0;

      int transaksiHari = 0;

      final grafik = List<double>.filled(7, 0);
      final penjualanProduk = <String, int>{};

      for (final item in daftarTransaksiSelesai) {
        final tanggal = DateTime.tryParse(
          item['tanggal_transaksi'].toString(),
        );

        if (tanggal == null) continue;

        final tanggalTransaksi = DateTime(
          tanggal.year,
          tanggal.month,
          tanggal.day,
        );

        final total = _angka(item['total']);

        if (tanggalTransaksi == hariIni) {
          totalHari += total;
          transaksiHari++;
        }

        if (!tanggalTransaksi.isBefore(awalMinggu) &&
            !tanggalTransaksi.isAfter(hariIni)) {
          totalMinggu += total;

          final indeks = tanggalTransaksi
              .difference(awalMinggu)
              .inDays;

          if (indeks >= 0 && indeks < 7) {
            grafik[indeks] += total;
          }
        }

        if (tanggal.year == sekarang.year &&
            tanggal.month == sekarang.month) {
          totalBulan += total;
        }

        final idTransaksi = item['id'] as int;

        final detail = await db.getDetailTransaksi(idTransaksi);

        for (final produk in detail) {
          final nama = produk['nama_produk'].toString();
          final jumlah =
              (produk['kuantitas'] as num?)?.toInt() ?? 0;

          penjualanProduk[nama] =
              (penjualanProduk[nama] ?? 0) + jumlah;
        }
      }

      final daftarProduk = penjualanProduk.entries.map((item) {
        return {
          'nama': item.key,
          'jumlah': item.value,
        };
      }).toList();

      daftarProduk.sort(
        (a, b) => (b['jumlah'] as int).compareTo(
          a['jumlah'] as int,
        ),
      );

      if (!mounted) return;

      setState(() {
        omzetHariIni = totalHari;
        omzetMingguIni = totalMinggu;
        omzetBulanIni = totalBulan;

        jumlahTransaksi =
            (ringkasan['jumlah_transaksi'] as num?)?.toInt() ??
                transaksiHari;

        jumlahProduk =
            (ringkasan['jumlah_produk'] as num?)?.toInt() ?? 0;

        produkTerlaris = daftarProduk.take(5).toList();
        penjualanMingguan = grafik;

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat laporan: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        title: const Text(
          'BOLON COFFEE',
          style: TextStyle(
            color: darkBrown,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _muatData,
            icon: const Icon(
              Icons.refresh_rounded,
              color: brown,
              size: 27,
            ),
            tooltip: 'Muat ulang laporan',
          ),
          IconButton(
            onPressed: _konfirmasiLogout,
            icon: const Icon(
              Icons.logout_rounded,
              color: brown,
              size: 25,
            ),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: brown,
        onRefresh: _muatData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Selamat Datang!',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: darkBrown,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Kelola coffee shop kamu dengan mudah.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.brown,
                ),
              ),

              const SizedBox(height: 12),

              // INFORMASI PERAN LOGIN
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: lightBrown.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.account_circle_rounded,
                      color: brown,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Login sebagai ${widget.role}',
                      style: const TextStyle(
                        color: darkBrown,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // BANNER UTAMA
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: brown,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.coffee_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'BOLON COFFEE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Fresh Coffee, Fresh Mood!',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // RINGKASAN HARI INI
              const Text(
                'Ringkasan Hari Ini',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkBrown,
                ),
              ),
              const SizedBox(height: 15),

              if (_loading)
                const Center(
                  child: CircularProgressIndicator(color: brown),
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        'Total Penjualan',
                        _rupiah(omzetHariIni),
                        Icons.payments_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard(
                        'Transaksi',
                        jumlahTransaksi.toString(),
                        Icons.receipt_long_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        'Omzet Minggu Ini',
                        _rupiah(omzetMingguIni),
                        Icons.date_range_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _statCard(
                        'Omzet Bulan Ini',
                        _rupiah(omzetBulanIni),
                        Icons.calendar_month_rounded,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 25),

              // GRAFIK PENJUALAN
              const Text(
                'Grafik Penjualan 7 Hari',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkBrown,
                ),
              ),
              const SizedBox(height: 15),

              _grafikPenjualan(),

              const SizedBox(height: 25),

              // PRODUK TERLARIS
              const Text(
                'Produk Terlaris',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkBrown,
                ),
              ),
              const SizedBox(height: 15),

              _daftarProdukTerlaris(),

              const SizedBox(height: 25),

              // INFORMASI PRODUK
              Row(
                children: [
                  Expanded(
                    child: _statCard(
                      'Produk Aktif',
                      _loading ? '-' : jumlahProduk.toString(),
                      Icons.inventory_2_outlined,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _statCard(
                      'Status Laporan',
                      _loading ? 'Memuat' : 'Terbaru',
                      Icons.analytics_outlined,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // MENU UTAMA
              const Text(
                'Menu Utama',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkBrown,
                ),
              ),
              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  if (_aksesMenu('Transaksi Kasir'))
                    _menuCard(
                      context,
                      'Transaksi Kasir',
                      Icons.point_of_sale_rounded,
                    ),

                  if (_aksesMenu('Kelola Produk'))
                    _menuCard(
                      context,
                      'Kelola Produk',
                      Icons.coffee_outlined,
                    ),

                  if (_aksesMenu('Kelola Stok'))
                    _menuCard(
                      context,
                      'Kelola Stok',
                      Icons.inventory_2_outlined,
                    ),

                  if (_aksesMenu('Riwayat Transaksi'))
                    _menuCard(
                      context,
                      'Riwayat Transaksi',
                      Icons.history_rounded,
                    ),

                  if (_aksesMenu('Kelola Member'))
                    _menuCard(
                      context,
                      'Kelola Member',
                      Icons.card_membership_rounded,
                    ),

                  if (_aksesMenu('Laporan Penjualan'))
                    _menuCard(
                      context,
                      'Laporan Penjualan',
                      Icons.bar_chart_rounded,
                    ),
                ],
              ),

              const SizedBox(height: 25),

              const Center(
                child: Text(
                  'BOLON COFFEE © 2026',
                  style: TextStyle(
                    color: Colors.brown,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // KARTU RINGKASAN
  Widget _statCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: brown, size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.brown,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: darkBrown,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // GRAFIK PENJUALAN SEDERHANA
  Widget _grafikPenjualan() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: brown),
      );
    }

    final nilaiMaksimum = penjualanMingguan.isEmpty
        ? 0.0
        : penjualanMingguan.reduce(
            (a, b) => a > b ? a : b,
          );

    final sekarang = DateTime.now();
    final awalMinggu = DateTime(
      sekarang.year,
      sekarang.month,
      sekarang.day,
    ).subtract(const Duration(days: 6));

    const namaHari = [
      'Sen',
      'Sel',
      'Rab',
      'Kam',
      'Jum',
      'Sab',
      'Min',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total: ${_rupiah(omzetMingguIni)}',
            style: const TextStyle(
              color: darkBrown,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 155,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final nilai = penjualanMingguan[index];

                final tinggi = nilaiMaksimum == 0
                    ? 5.0
                    : (nilai / nilaiMaksimum * 105)
                        .clamp(5.0, 105.0)
                        .toDouble();

                final tanggal = awalMinggu.add(
                  Duration(days: index),
                );

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        nilai > 0 ? _rupiah(nilai) : '0',
                        style: const TextStyle(
                          fontSize: 8,
                          color: Colors.brown,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: tinggi,
                        width: 19,
                        decoration: BoxDecoration(
                          color: brown,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        namaHari[tanggal.weekday - 1],
                        style: const TextStyle(
                          fontSize: 10,
                          color: darkBrown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  // DAFTAR PRODUK TERLARIS
  Widget _daftarProdukTerlaris() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: brown),
      );
    }

    if (produkTerlaris.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          children: [
            Icon(
              Icons.coffee_outlined,
              color: lightBrown,
              size: 40,
            ),
            SizedBox(height: 10),
            Text(
              'Belum ada data penjualan produk.',
              style: TextStyle(color: Colors.brown),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.brown.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: List.generate(produkTerlaris.length, (index) {
          final produk = produkTerlaris[index];

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: cream,
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: brown,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            title: Text(
              produk['nama'].toString(),
              style: const TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            trailing: Text(
              '${produk['jumlah']} terjual',
              style: const TextStyle(
                color: brown,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }),
      ),
    );
  }

  // MENU UTAMA
  Widget _menuCard(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        if (!_aksesMenu(title)) return;

        if (title == 'Transaksi Kasir') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const TransaksiKasirPage(),
            ),
          ).then((_) => _muatData());
        } else if (title == 'Kelola Produk') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const KelolaProdukPage(),
            ),
          ).then((_) => _muatData());
        } else if (title == 'Kelola Stok') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const KelolaStokPage(),
            ),
          ).then((_) => _muatData());
        } else if (title == 'Riwayat Transaksi') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RiwayatTransaksiPage(),
            ),
          ).then((_) => _muatData());
        } else if (title == 'Kelola Member') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const KelolaMemberPage(),
            ),
          ).then((_) => _muatData());
        } else if (title == 'Laporan Penjualan') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const LaporanPenjualanPage(),
            ),
          ).then((_) => _muatData());
        }
      },
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.brown.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: brown,
              size: 35,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: darkBrown,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
