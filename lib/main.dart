import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'database/database_helper.dart';
import 'pages/splash_login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi database SQLite untuk Chrome/Web.
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  // Membuka database BOLON COFFEE.
  await DatabaseHelper.instance.database;

  // Memasukkan 8 menu kopi awal jika tabel masih kosong.
  await DatabaseHelper.instance.isiMenuAwal();

  // Memasukkan 25 menu tambahan jika belum tersedia.
  await DatabaseHelper.instance.isiMenuTambahan();

  runApp(const BolonCoffeeApp());
}

class BolonCoffeeApp extends StatelessWidget {
  const BolonCoffeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BOLON COFFEE',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFFAF7F2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF795548),
          primary: const Color(0xFF795548),
          secondary: const Color(0xFFD7B899),
        ),
        fontFamily: 'Roboto',
      ),
      home: const SplashLoginPage(),
    );
  }
}
