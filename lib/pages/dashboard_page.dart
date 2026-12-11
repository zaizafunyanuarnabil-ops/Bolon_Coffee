import 'package:flutter/material.dart';

import 'kelola_produk_page.dart';
import 'kelola_stok_page.dart';
import 'transaksi_kasir_page.dart';
import 'riwayat_transaksi_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);
  static const Color lightBrown = Color(0xFFD7B899);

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
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Fitur profil akan segera dibuat'),
                ),
              );
            },
            icon: const Icon(
              Icons.account_circle_outlined,
              color: brown,
              size: 30,
            ),
          ),
        ],
      ),

      body: SingleChildScrollView(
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

            // RINGKASAN
            const Text(
              'Ringkasan Hari Ini',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: darkBrown,
              ),
            ),

            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: _statCard(
                    'Total Penjualan',
                    'Rp0',
                    Icons.payments_outlined,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _statCard(
                    'Transaksi',
                    '0',
                    Icons.receipt_long_outlined,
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
                _menuCard(
                  context,
                  'Transaksi Kasir',
                  Icons.point_of_sale_rounded,
                ),

                _menuCard(
                  context,
                  'Kelola Produk',
                  Icons.coffee_outlined,
                ),

                _menuCard(
                  context,
                  'Kelola Stok',
                  Icons.inventory_2_outlined,
                ),

                _menuCard(
                  context,
                  'Riwayat Transaksi',
                  Icons.history_rounded,
                ),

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
    );
  }

  // KARTU RINGKASAN
  static Widget _statCard(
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
            color: Colors.brown.withOpacity(0.08),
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

          Text(
            value,
            style: const TextStyle(
              color: darkBrown,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // MENU UTAMA
  static Widget _menuCard(
    BuildContext context,
    String title,
    IconData icon,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),

      onTap: () {

        if (title == 'Transaksi Kasir') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const TransaksiKasirPage(),
            ),
          );

        } else if (title == 'Kelola Produk') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const KelolaProdukPage(),
            ),
          );

        } else if (title == 'Kelola Stok') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const KelolaStokPage(),
            ),
          );

        } else if (title == 'Riwayat Transaksi') {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RiwayatTransaksiPage(),
            ),
          );

        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title akan segera dibuat'),
            ),
          );
        }
      },

      child: Container(
        padding: const EdgeInsets.all(15),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.brown.withOpacity(0.08),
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
