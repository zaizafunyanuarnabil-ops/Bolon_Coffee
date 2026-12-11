import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

// Database utama BOLON COFFEE
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('bolon_coffee.db');
    return _database!;
  }

  // Membuka database
  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
    );
  }

  // Membuat seluruh tabel database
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

    // 3. Tabel Transaksi
    await db.execute('''
      CREATE TABLE transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT NOT NULL UNIQUE,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER,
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
          REFERENCES karyawan(id) ON DELETE SET NULL
      )
    ''');

    // 4. Tabel Detail Transaksi
    await db.execute('''
      CREATE TABLE detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER,
        nama_produk TEXT NOT NULL,
        harga REAL NOT NULL,
        kuantitas INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi(id) ON DELETE CASCADE,
        FOREIGN KEY (id_produk)
          REFERENCES produk(id) ON DELETE SET NULL
      )
    ''');

    // 5. Tabel Profil Toko
    await db.execute('''
      CREATE TABLE profil_toko (
        id INTEGER PRIMARY KEY CHECK(id = 1),
        nama_toko TEXT NOT NULL,
        alamat TEXT,
        nomor_wa TEXT,
        footer_struk TEXT,
        updated_at TEXT
      )
    ''');

    // 6. Tabel Riwayat Stok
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

    // Index untuk mempercepat pencarian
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

    // Data awal profil toko
    await db.insert('profil_toko', {
      'id': 1,
      'nama_toko': 'BOLON COFFEE',
      'alamat': '',
      'nomor_wa': '',
      'footer_struk': 'Terima kasih telah berkunjung!',
    });
  }

  // =========================
  // DATA PRODUK
  // =========================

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
    return await db.insert('produk', data);
  }

  // Memasukkan 8 menu awal BOLON COFFEE
  Future<void> isiMenuAwal() async {
    final db = await database;

    final jumlahProduk = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM produk'),
    );

    // Tidak memasukkan ulang jika sudah ada produk.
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
  }

  Future<int> updateProduk(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    return await db.update(
      'produk',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteProduk(int id) async {
    final db = await database;

    // Nonaktifkan produk agar riwayat transaksi tetap aman.
    return await db.update(
      'produk',
      {'aktif': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================
  // DATA KARYAWAN
  // =========================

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
    return await db.insert('karyawan', data);
  }

  Future<int> updateKaryawan(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await database;

    return await db.update(
      'karyawan',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================
  // PENGELOLAAN STOK
  // =========================

  Future<void> ubahStok({
    required int idProduk,
    required int jumlah,
    required String jenis,
    String? catatan,
  }) async {
    final db = await database;

    // Validasi jenis perubahan stok
    if (!['Masuk', 'Keluar', 'Penyesuaian'].contains(jenis)) {
      throw ArgumentError('Jenis perubahan stok tidak valid.');
    }

    // Penyesuaian boleh bernilai 0.
    if (jenis == 'Penyesuaian' && jumlah < 0) {
      throw ArgumentError('Stok tidak boleh negatif.');
    }

    // Stok masuk dan keluar harus lebih dari 0.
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

      // Memperbarui stok produk
      await txn.update(
        'produk',
        {
          'stok': stokBaru,
          'updated_at': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [idProduk],
      );

      // Menyimpan riwayat perubahan stok
      await txn.insert('riwayat_stok', {
        'id_produk': idProduk,
        'jenis': jenis,
        'jumlah': jumlah,
        'catatan': catatan,
      });
    });
  }

  // =========================
  // MENYIMPAN TRANSAKSI
  // =========================

  Future<int> simpanTransaksi({
    required Map<String, dynamic> transaksi,
    required List<Map<String, dynamic>> detail,
  }) async {
    final db = await database;

    if (detail.isEmpty) {
      throw StateError('Keranjang masih kosong.');
    }

    return await db.transaction((txn) async {

      // Periksa ketersediaan stok sebelum menyimpan.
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

      // Simpan transaksi utama.
      final idTransaksi = await txn.insert(
        'transaksi',
        transaksi,
      );

      // Simpan detail dan kurangi stok.
      for (final item in detail) {
        await txn.insert(
          'detail_transaksi',
          {
            ...item,
            'id_transaksi': idTransaksi,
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

      return idTransaksi;
    });
  }

  // =========================
  // RIWAYAT TRANSAKSI
  // =========================

  Future<List<Map<String, dynamic>>> getTransaksi() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT
        transaksi.*,
        karyawan.nama_karyawan
      FROM transaksi
      LEFT JOIN karyawan
        ON transaksi.id_karyawan = karyawan.id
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

  // =========================
  // PROFIL TOKO
  // =========================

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

    return await db.update(
      'profil_toko',
      {
        ...data,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = 1',
    );
  }

  // =========================
  // RINGKASAN DASHBOARD
  // =========================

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

  // Menutup database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
