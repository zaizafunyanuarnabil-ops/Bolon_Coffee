
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';

// Database utama BOLON COFFEE
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  // ==========================================
  // SISTEM SINKRONISASI DATA
  // ==========================================

  // Semua halaman dapat mendengarkan perubahan ini.
  static final ValueNotifier<int> perubahanData =
      ValueNotifier<int>(0);

  // Panggil setelah perubahan database berhasil.
  static void beriTahuPerubahan() {
    perubahanData.value++;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('bolon_coffee.db');
    return _database!;
  }

  // ==========================================
  // MEMBUKA DATABASE
  // ==========================================

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  // ==========================================
  // MIGRASI DATABASE
  // ==========================================

  Future<void> _upgradeDB(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Migrasi versi 1 ke versi 2
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE pelanggan (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nama_pelanggan TEXT NOT NULL,
          nomor_wa TEXT NOT NULL,
          kode_member TEXT UNIQUE,
          status_member INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
        )
      ''');

      await db.execute('''
        ALTER TABLE transaksi
        ADD COLUMN id_pelanggan INTEGER
        REFERENCES pelanggan(id) ON DELETE SET NULL
      ''');

      await db.execute('''
        CREATE INDEX idx_transaksi_pelanggan
        ON transaksi(id_pelanggan)
      ''');
    }

    // Migrasi versi 2 ke versi 3
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE pelanggan ADD COLUMN alamat TEXT',
      );

      await db.execute(
        'ALTER TABLE pelanggan ADD COLUMN latitude REAL',
      );

      await db.execute(
        'ALTER TABLE pelanggan ADD COLUMN longitude REAL',
      );

      await db.execute(
        'ALTER TABLE profil_toko ADD COLUMN latitude REAL',
      );

      await db.execute(
        'ALTER TABLE profil_toko ADD COLUMN longitude REAL',
      );
    }

    // Migrasi versi 3 ke versi 4
    if (oldVersion < 4) {
      await db.execute('''
        ALTER TABLE produk
        ADD COLUMN diskon REAL NOT NULL DEFAULT 0
      ''');
    }

    // Migrasi versi 4 ke versi 5
    if (oldVersion < 5) {
      await db.execute('''
        ALTER TABLE detail_transaksi
        ADD COLUMN harga_normal REAL NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        ALTER TABLE detail_transaksi
        ADD COLUMN diskon_persen REAL NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        UPDATE detail_transaksi
        SET harga_normal = harga
        WHERE harga_normal = 0
      ''');
    }
  }

  // ==========================================
  // MEMBUAT TABEL DATABASE BARU
  // ==========================================

  Future<void> _createDB(Database db, int version) async {
    // 1. Tabel Produk
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT NOT NULL UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        deskripsi TEXT,
        harga_modal REAL NOT NULL DEFAULT 0,
        harga_jual REAL NOT NULL,
        diskon REAL NOT NULL DEFAULT 0,
        stok INTEGER NOT NULL DEFAULT 0 CHECK(stok >= 0),
        stok_minimum INTEGER NOT NULL DEFAULT 0,
        gambar_url TEXT,
        aktif INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        updated_at TEXT
      )
    ''');

    // 2. Tabel Karyawan
    await db.execute('''
      CREATE TABLE karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_karyawan TEXT NOT NULL UNIQUE,
        nama_karyawan TEXT NOT NULL,
        pin_hash TEXT NOT NULL,
        peran TEXT NOT NULL
          CHECK(peran IN ('Admin', 'Kasir', 'Manajer')),
        nomor_wa TEXT,
        aktif INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 3. Tabel Pelanggan dan Member
    await db.execute('''
      CREATE TABLE pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        kode_member TEXT UNIQUE,
        status_member INTEGER NOT NULL DEFAULT 0,
        alamat TEXT,
        latitude REAL,
        longitude REAL,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // 4. Tabel Transaksi
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT NOT NULL UNIQUE,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER,
        id_pelanggan INTEGER,
        subtotal REAL NOT NULL DEFAULT 0,
        diskon REAL NOT NULL DEFAULT 0,
        total REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL
          CHECK(metode_pembayaran IN ('Tunai', 'QRIS', 'Transfer')),
        nominal_bayar REAL NOT NULL DEFAULT 0,
        kembalian REAL NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'Selesai',
        catatan TEXT,
        created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_karyawan)
          REFERENCES karyawan(id) ON DELETE SET NULL,
        FOREIGN KEY (id_pelanggan)
          REFERENCES pelanggan(id) ON DELETE SET NULL
      )
    ''');

    // 5. Tabel Detail Transaksi
    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER,
        nama_produk TEXT NOT NULL,
        harga_normal REAL NOT NULL DEFAULT 0,
        diskon_persen REAL NOT NULL DEFAULT 0,
        harga REAL NOT NULL,
        kuantitas INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi(id) ON DELETE CASCADE,
        FOREIGN KEY (id_produk)
          REFERENCES produk(id) ON DELETE SET NULL
      )
    ''');

    // 6. Tabel Profil Toko
    await db.execute('''
      CREATE TABLE profil_toko (
        id INTEGER PRIMARY KEY CHECK(id = 1),
        nama_toko TEXT NOT NULL,
        alamat TEXT,
        nomor_wa TEXT,
        footer_struk TEXT,
        latitude REAL,
        longitude REAL,
        updated_at TEXT
      )
    ''');

    // 7. Tabel Riwayat Stok
    await db.execute('''
      CREATE TABLE riwayat_stok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_produk INTEGER NOT NULL,
        jenis TEXT NOT NULL
          CHECK(jenis IN ('Masuk', 'Keluar', 'Penjualan', 'Penyesuaian')),
        jumlah INTEGER NOT NULL,
        catatan TEXT,
        tanggal TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (id_produk)
          REFERENCES produk(id) ON DELETE CASCADE
      )
    ''');

    // Index database
    await db.execute('''
      CREATE INDEX idx_produk_kategori
      ON produk(kategori)
    ''');

    await db.execute('''
      CREATE INDEX idx_transaksi_tanggal
      ON transaksi(tanggal_transaksi)
    ''');

    await db.execute('''
      CREATE INDEX idx_detail_transaksi
      ON detail_transaksi(id_transaksi)
    ''');

    await db.execute('''
      CREATE INDEX idx_transaksi_pelanggan
      ON transaksi(id_pelanggan)
    ''');

    // Profil toko awal
    await db.insert('profil_toko', {
      'id': 1,
      'nama_toko': 'BOLON COFFEE',
      'alamat': '',
      'nomor_wa': '',
      'footer_struk': 'Terima kasih telah berkunjung!',
    });
  }

  // ==========================================
  // DATA PRODUK
  // ==========================================

  Future<List<Map<String, dynamic>>> getProduk() async {
    final db = await database;

    return await db.query(
      'produk',
      where: 'aktif = ?',
      whereArgs: [1],
      orderBy: 'nama_produk ASC',
    );
  }

  Future<int> insertProduk(Map<String, dynamic> data) async {
    final db = await database;
    final hasil = await db.insert('produk', data);

    beriTahuPerubahan();
    return hasil;
  }

  Future<int> updateProduk(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final hasil = await db.update(
      'produk',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  Future<int> deleteProduk(int id) async {
    final db = await database;

    final hasil = await db.update(
      'produk',
      {'aktif': 0},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  // ==========================================
  // MENU AWAL BOLON COFFEE
  // ==========================================

  Future<void> isiMenuAwal() async {
    final db = await database;

    final jumlahProduk = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM produk'),
    );

    if (jumlahProduk != 0) return;

    final daftarMenu = [
      {
        'kode_produk': 'BC001',
        'nama_produk': 'Cappuccino',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 35000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC002',
        'nama_produk': 'Latte',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 35000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC003',
        'nama_produk': 'Hot Chocolate',
        'kategori': 'Non Coffee',
        'harga_modal': 0,
        'harga_jual': 35000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC004',
        'nama_produk': 'Americano',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 27000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC005',
        'nama_produk': 'Cocoa',
        'kategori': 'Non Coffee',
        'harga_modal': 0,
        'harga_jual': 35000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC006',
        'nama_produk': 'Cortado',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 27000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC007',
        'nama_produk': 'Espresso',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 24000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
      {
        'kode_produk': 'BC008',
        'nama_produk': 'Americano with Milk',
        'kategori': 'Coffee',
        'harga_modal': 0,
        'harga_jual': 31000,
        'stok': 0,
        'stok_minimum': 5,
        'aktif': 1,
      },
    ];

    await db.transaction((txn) async {
      for (final menu in daftarMenu) {
        await txn.insert('produk', menu);
      }
    });

    beriTahuPerubahan();
  }

  // ==========================================
  // 25 MENU TAMBAHAN
  // ==========================================

  Future<void> isiMenuTambahan() async {
    final db = await database;

    final daftarMenu = [
      // TEA
      {
        'kode_produk': 'BC009',
        'nama_produk': 'Original Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 12000,
      },
      {
        'kode_produk': 'BC010',
        'nama_produk': 'Lemon Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 18000,
      },
      {
        'kode_produk': 'BC011',
        'nama_produk': 'Lychee Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 20000,
      },
      {
        'kode_produk': 'BC012',
        'nama_produk': 'Peach Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 20000,
      },
      {
        'kode_produk': 'BC013',
        'nama_produk': 'Milk Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 22000,
      },
      {
        'kode_produk': 'BC014',
        'nama_produk': 'Matcha Latte',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 27000,
      },
      {
        'kode_produk': 'BC015',
        'nama_produk': 'Thai Tea',
        'kategori': 'Tea',
        'harga_modal': 0,
        'harga_jual': 22000,
      },

      // MAKANAN
      {
        'kode_produk': 'BC016',
        'nama_produk': 'Chicken Katsu Rice Bowl',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 30000,
      },
      {
        'kode_produk': 'BC017',
        'nama_produk': 'Chicken Teriyaki Rice Bowl',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 30000,
      },
      {
        'kode_produk': 'BC018',
        'nama_produk': 'Spicy Chicken Rice Bowl',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 28000,
      },
      {
        'kode_produk': 'BC019',
        'nama_produk': 'Beef Blackpepper Rice Bowl',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 35000,
      },
      {
        'kode_produk': 'BC020',
        'nama_produk': 'Creamy Carbonara',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 32000,
      },
      {
        'kode_produk': 'BC021',
        'nama_produk': 'Spaghetti Bolognese',
        'kategori': 'Makanan',
        'harga_modal': 0,
        'harga_jual': 30000,
      },

      // SNACK
      {
        'kode_produk': 'BC022',
        'nama_produk': 'French Fries',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 18000,
      },
      {
        'kode_produk': 'BC023',
        'nama_produk': 'Chicken Nuggets',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 20000,
      },
      {
        'kode_produk': 'BC024',
        'nama_produk': 'Onion Rings',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 20000,
      },
      {
        'kode_produk': 'BC025',
        'nama_produk': 'Chicken Wings',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 25000,
      },
      {
        'kode_produk': 'BC026',
        'nama_produk': 'Sausage Platter',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 23000,
      },
      {
        'kode_produk': 'BC027',
        'nama_produk': 'Mix Platter',
        'kategori': 'Snack',
        'harga_modal': 0,
        'harga_jual': 30000,
      },

      // DESSERT
      {
        'kode_produk': 'BC028',
        'nama_produk': 'Chocolate Brownies',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 20000,
        },
      {
        'kode_produk': 'BC029',
        'nama_produk': 'Classic Cheesecake',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 28000,
      },
      {
        'kode_produk': 'BC030',
        'nama_produk': 'Tiramisu Cup',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 25000,
      },
      {
        'kode_produk': 'BC031',
        'nama_produk': 'Chocolate Pudding',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 18000,
      },
      {
        'kode_produk': 'BC032',
        'nama_produk': 'Waffle Ice Cream',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 25000,
      },
      {
        'kode_produk': 'BC033',
        'nama_produk': 'Choco Lava Cake',
        'kategori': 'Dessert',
        'harga_modal': 0,
        'harga_jual': 28000,
      },
    ];

    bool adaPerubahan = false;

    await db.transaction((txn) async {
      for (final menu in daftarMenu) {
        final produkSudahAda = await txn.query(
          'produk',
          columns: ['id'],
          where: 'kode_produk = ?',
          whereArgs: [menu['kode_produk']],
          limit: 1,
        );

        if (produkSudahAda.isNotEmpty) continue;

        await txn.insert('produk', {
          ...menu,
          'stok': 10,
          'stok_minimum': 5,
          'aktif': 1,
        });

        adaPerubahan = true;
      }
    });

    if (adaPerubahan) beriTahuPerubahan();
  }

  // ==========================================
  // DATA KARYAWAN
  // ==========================================

  Future<List<Map<String, dynamic>>> getKaryawan() async {
    final db = await database;

    return await db.query(
      'karyawan',
      where: 'aktif = ?',
      whereArgs: [1],
      orderBy: 'nama_karyawan ASC',
    );
  }

  Future<int> insertKaryawan(Map<String, dynamic> data) async {
    final db = await database;
    final hasil = await db.insert('karyawan', data);

    beriTahuPerubahan();
    return hasil;
  }

  Future<int> updateKaryawan(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final hasil = await db.update(
      'karyawan',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  // ==========================================
  // DATA PELANGGAN DAN MEMBER
  // ==========================================

  Future<List<Map<String, dynamic>>> getPelanggan() async {
    final db = await database;

    return await db.query(
      'pelanggan',
      orderBy: 'nama_pelanggan ASC',
    );
  }

  Future<List<Map<String, dynamic>>> getMember() async {
    final db = await database;

    return await db.query(
      'pelanggan',
      where: 'status_member = ?',
      whereArgs: [1],
      orderBy: 'nama_pelanggan ASC',
    );
  }

  Future<Map<String, dynamic>?> getPelangganById(int id) async {
    final db = await database;

    final hasil = await db.query(
      'pelanggan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (hasil.isEmpty) return null;

    return hasil.first;
  }

  Future<int> insertPelanggan(
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final hasil = await db.insert(
      'pelanggan',
      data,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    beriTahuPerubahan();
    return hasil;
  }

  Future<int> updatePelanggan(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final hasil = await db.update(
      'pelanggan',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  Future<int> deletePelanggan(int id) async {
    final db = await database;

    final hasil = await db.delete(
      'pelanggan',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  // ==========================================
  // PENGELOLAAN STOK
  // ==========================================

  Future<void> ubahStok({
    required int idProduk,
    required int jumlah,
    required String jenis,
    String? catatan,
  }) async {
    final db = await database;

    if (!['Masuk', 'Keluar', 'Penyesuaian'].contains(jenis)) {
      throw ArgumentError('Jenis perubahan stok tidak valid.');
    }

    if (jenis == 'Penyesuaian' && jumlah < 0) {
      throw ArgumentError('Stok tidak boleh negatif.');
    }

    if (jenis != 'Penyesuaian' && jumlah <= 0) {
      throw ArgumentError('Jumlah stok harus lebih dari nol.');
    }

    await db.transaction((txn) async {
      final hasil = await txn.query(
        'produk',
        columns: ['stok'],
        where: 'id = ? AND aktif = 1',
        whereArgs: [idProduk],
      );

      if (hasil.isEmpty) {
        throw StateError('Produk tidak ditemukan.');
      }

      final stokSekarang = hasil.first['stok'] as int;

      int stokBaru;

      if (jenis == 'Masuk') {
        stokBaru = stokSekarang + jumlah;
      } else if (jenis == 'Keluar') {
        stokBaru = stokSekarang - jumlah;
      } else {
        stokBaru = jumlah;
      }

      if (stokBaru < 0) {
        throw StateError('Stok tidak mencukupi.');
      }

      await txn.update(
        'produk',
        {
          'stok': stokBaru,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [idProduk],
      );

      await txn.insert('riwayat_stok', {
        'id_produk': idProduk,
        'jenis': jenis,
        'jumlah': jumlah,
        'catatan': catatan,
      });
    });

    beriTahuPerubahan();
  }

  // ==========================================
  // MENYIMPAN TRANSAKSI
  // ==========================================

  Future<int> simpanTransaksi({
    required Map<String, dynamic> transaksi,
    required List<Map<String, dynamic>> detail,
  }) async {
    final db = await database;

    if (detail.isEmpty) {
      throw StateError('Keranjang masih kosong.');
    }

    final idTransaksi = await db.transaction((txn) async {
      // Periksa ketersediaan stok
      for (final item in detail) {
        final produk = await txn.query(
          'produk',
          columns: ['stok', 'nama_produk'],
          where: 'id = ? AND aktif = 1',
          whereArgs: [item['id_produk']],
        );

        if (produk.isEmpty) {
          throw StateError('Produk tidak ditemukan.');
        }

        final stok = produk.first['stok'] as int;
        final kuantitas = item['kuantitas'] as int;

        if (kuantitas <= 0 || stok < kuantitas) {
          throw StateError(
            'Stok ${produk.first['nama_produk']} tidak mencukupi.',
          );
        }
      }

      // Validasi pelanggan
      final idPelanggan = transaksi['id_pelanggan'];

      if (idPelanggan != null) {
        final pelanggan = await txn.query(
          'pelanggan',
          columns: ['id', 'status_member'],
          where: 'id = ?',
          whereArgs: [idPelanggan],
        );

        if (pelanggan.isEmpty) {
          throw StateError('Data pelanggan tidak ditemukan.');
        }

        if (pelanggan.first['status_member'] != 1) {
          throw StateError(
            'Pelanggan yang dipilih bukan member aktif.',
          );
        }
      }

      // Simpan transaksi utama
      final idBaru = await txn.insert(
        'transaksi',
        transaksi,
      );

      // Simpan detail dan kurangi stok
      for (final item in detail) {
        await txn.insert(
          'detail_transaksi',
          {
            ...item,
            'id_transaksi': idBaru,
          },
        );

        await txn.rawUpdate(
          '''
          UPDATE produk
          SET stok = stok - ?,
              updated_at = ?
          WHERE id = ?
          ''',
          [
            item['kuantitas'],
            DateTime.now().toIso8601String(),
            item['id_produk'],
          ],
        );

        await txn.insert('riwayat_stok', {
          'id_produk': item['id_produk'],
          'jenis': 'Penjualan',
          'jumlah': item['kuantitas'],
          'catatan': 'Penjualan ${transaksi['nomor_faktur']}',
        });
      }

      return idBaru;
    });

    // Beri tahu seluruh halaman setelah transaksi berhasil.
    beriTahuPerubahan();

    return idTransaksi;
  }

  // ==========================================
  // RIWAYAT TRANSAKSI
  // ==========================================

  Future<List<Map<String, dynamic>>> getTransaksi() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT
        transaksi.*,
        karyawan.nama_karyawan,
        pelanggan.nama_pelanggan,
        pelanggan.nomor_wa,
        pelanggan.kode_member,
        pelanggan.status_member
      FROM transaksi
      LEFT JOIN karyawan
        ON transaksi.id_karyawan = karyawan.id
      LEFT JOIN pelanggan
        ON transaksi.id_pelanggan = pelanggan.id
      ORDER BY transaksi.tanggal_transaksi DESC
    ''');
  }

  Future<List<Map<String, dynamic>>> getDetailTransaksi(
    int idTransaksi,
  ) async {
    final db = await database;

    return await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
    );
  }

  // ==========================================
  // PROFIL TOKO
  // ==========================================

  Future<Map<String, dynamic>?> getProfilToko() async {
    final db = await database;

    final hasil = await db.query(
      'profil_toko',
      where: 'id = 1',
    );

    if (hasil.isEmpty) return null;

    return hasil.first;
  }

  Future<int> updateProfilToko(
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    final hasil = await db.update(
      'profil_toko',
      {
        ...data,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = 1',
    );

    if (hasil > 0) beriTahuPerubahan();

    return hasil;
  }

  // ==========================================
  // RINGKASAN DASHBOARD
  // ==========================================

  Future<Map<String, dynamic>> getRingkasanHariIni() async {
    final db = await database;

    final hariIni = DateTime.now()
        .toIso8601String()
        .substring(0, 10);

    final hasil = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total), 0) AS total_penjualan,
        COUNT(*) AS jumlah_transaksi
      FROM transaksi
      WHERE substr(tanggal_transaksi, 1, 10) = ?
        AND status = 'Selesai'
      ''',
      [hariIni],
    );

    final produk = await db.rawQuery('''
      SELECT COUNT(*) AS jumlah_produk
      FROM produk
      WHERE aktif = 1
    ''');

    return {
      'total_penjualan': hasil.first['total_penjualan'],
      'jumlah_transaksi': hasil.first['jumlah_transaksi'],
      'jumlah_produk': produk.first['jumlah_produk'],
    };
  }

  // ==========================================
  // MENUTUP DATABASE
  // ==========================================

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
