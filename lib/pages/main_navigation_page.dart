
import 'package:flutter/material.dart';

import 'dashboard_page.dart';
import 'transaksi_kasir_page.dart';
import 'riwayat_transaksi_page.dart';
import 'profil_toko_page.dart';

class MainNavigationPage extends StatefulWidget {
  final String role;

  const MainNavigationPage({
    super.key,
    required this.role,
  });

  @override
  State<MainNavigationPage> createState() =>
      _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  static const Color brown = Color(0xFF795548);
  static const Color cream = Color(0xFFFAF7F2);

  int _selectedIndex = 0;

  List<_NavigationItem> get _navigationItems {
    final items = <_NavigationItem>[
      _NavigationItem(
        label: 'Beranda',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        page: DashboardPage(role: widget.role),
      ),
    ];

    if (widget.role != 'Manajer') {
      items.add(
        _NavigationItem(
          label: 'Kasir',
          icon: Icons.point_of_sale_outlined,
          activeIcon: Icons.point_of_sale_rounded,
          page: const TransaksiKasirPage(),
        ),
      );
    }

    items.add(
      _NavigationItem(
        label: 'Riwayat',
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        page: const RiwayatTransaksiPage(),
      ),
    );

    if (widget.role == 'Admin') {
      items.add(
        _NavigationItem(
          label: 'Toko',
          icon: Icons.store_outlined,
          activeIcon: Icons.store_rounded,
          page: const ProfilTokoPage(),
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final items = _navigationItems;

    if (_selectedIndex >= items.length) {
      _selectedIndex = 0;
    }

    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: items.map((item) => item.page).toList(),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: NavigationBar(
          height: 70,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFEADFD5),
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          destinations: items.map((item) {
            return NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(
                item.activeIcon,
                color: brown,
              ),
              label: item.label,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NavigationItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget page;

  const _NavigationItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.page,
  });
}
