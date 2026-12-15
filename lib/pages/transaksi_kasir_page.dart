
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../database/database_helper.dart';
import '../helpers/struk_helper.dart';

class TransaksiKasirPage extends StatefulWidget {
  const TransaksiKasirPage({super.key});

  @override
  State<TransaksiKasirPage> createState() => _TransaksiKasirPageState();
}

class _TransaksiKasirPageState extends State<TransaksiKasirPage> {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);
  static const Color blue = Color(0xFF294B91);

  List<Map<String, dynamic>> _produk = [];
  List<Map<String, dynamic>> _karyawan = [];
  List<Map<String, dynamic>> _member = [];

  final Map<int, Map<String, dynamic>> _keranjang = {};

  int? _idKaryawanAktif;
  int? _idMemberAktif;

  bool _loading = true;
  bool _menyimpan = false;
  bool _memuatUlang = false;

  String _kategori = 'Semua';
  String _pencarian = '';

  final TextEditingController _searchController =
      TextEditingController();

  final List<String> _kategoriList = [
    'Semua',
    'Coffee',
    'Non Coffee',
    'Tea',
    'Makanan',
    'Snack',
    'Dessert',
  ];

  @override
  void initState() {
    super.initState();
    _inisialisasiData();
  }

  Future<void> _inisialisasiData() async {
    await Future.wait([
      _muatProduk(),
      _muatKaryawan(),
      _muatMember(),
    ]);

    if (!mounted) return;

    DatabaseHelper.perubahanData.addListener(_onPerubahanData);
  }

  void _onPerubahanData() {
    if (!mounted || _memuatUlang) return;

    _muatSemuaData();
  }

  Future<void> _muatSemuaData() async {
    if (!mounted) return;

    _memuatUlang = true;

    try {
      await Future.wait([
        _muatProduk(),
        _muatKaryawan(),
        _muatMember(),
      ]);
    } finally {
      _memuatUlang = false;
    }
  }

  @override
  void dispose() {
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);
    _searchController.dispose();
    super.dispose();
  }

  // =========================
  // MEMUAT DATA
  // =========================

  Future<void> _muatProduk() async {
    try {
      final data = await DatabaseHelper.instance.getProduk();

      if (!mounted) return;

      final produkTerbaru = {
        for (final item in data) item['id'] as int: item,
      };

      final idKeranjang = _keranjang.keys.toList();

      for (final id in idKeranjang) {
        final produk = produkTerbaru[id];

        if (produk == null) {
          _keranjang.remove(id);
          continue;
        }

        final stok = (produk['stok'] as num).toInt();
        final jumlah = _keranjang[id]!['jumlah'] as int;

        if (stok <= 0) {
          _keranjang.remove(id);
          continue;
        }

        if (jumlah > stok) {
          _keranjang[id]!['jumlah'] = stok;
        }

        _keranjang[id]!['produk'] =
            Map<String, dynamic>.from(produk);
      }

      setState(() {
        _produk = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _pesan('Gagal memuat produk: $e');
    }
  }

  Future<void> _muatKaryawan() async {
    try {
      final daftarAwal = ['Ela', 'Aulia', 'Nabilah', 'Naza'];

      for (int i = 0; i < daftarAwal.length; i++) {
        final kode =
            'BC-KSR-${(i + 1).toString().padLeft(3, '0')}';

        final dataLama =
            await DatabaseHelper.instance.getKaryawan();

        final sudahAda = dataLama.any(
          (item) => item['kode_karyawan'] == kode,
        );

        if (!sudahAda) {
          await DatabaseHelper.instance.insertKaryawan({
            'kode_karyawan': kode,
            'nama_karyawan': daftarAwal[i],
            'pin_hash': 'tidak_digunakan',
            'peran': 'Kasir',
            'aktif': 1,
          });
        }
      }

      final data = await DatabaseHelper.instance.getKaryawan();

      if (!mounted) return;

      setState(() {
        _karyawan = data;

        final kasirMasihAda = data.any(
          (item) => item['id'] == _idKaryawanAktif,
        );

        if (!kasirMasihAda) {
          _idKaryawanAktif =
              data.isNotEmpty ? data.first['id'] as int : null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      _pesan('Gagal memuat data kasir: $e');
    }
  }

  Future<void> _muatMember() async {
    try {
      final data = await DatabaseHelper.instance.getMember();

      if (!mounted) return;

      setState(() {
        _member = data;

        final memberMasihAda = data.any(
          (item) => item['id'] == _idMemberAktif,
        );

        if (!memberMasihAda) {
          _idMemberAktif = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      _pesan('Gagal memuat data member: $e');
    }
  }

  // =========================
  // FOTO PRODUK
  // =========================

  Widget _gambarProduk(Map<String, dynamic> produk) {
    final gambar = produk['gambar_url']?.toString().trim() ?? '';

    if (gambar.isEmpty) {
      return _placeholderGambar();
    }

    try {
      String dataGambar = gambar;

      // Mendukung Base64 biasa maupun format data URI.
      if (dataGambar.startsWith('data:image') &&
          dataGambar.contains(',')) {
        dataGambar = dataGambar.split(',').last;
      }

      dataGambar = dataGambar.replaceAll(RegExp(r'\s+'), '');

      final bytes = base64Decode(base64.normalize(dataGambar));

      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          bytes,
          width: double.infinity,
          height: 100,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return _placeholderGambar();
          },
        ),
      );
    } catch (e) {
      return _placeholderGambar();
    }
  }

  Widget _placeholderGambar() {
    return Container(
      width: double.infinity,
      height: 100,
      decoration: BoxDecoration(
        color: const Color(0xFFF1E8DF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.coffee_rounded,
        size: 45,
        color: brown,
      ),
    );
  }

  // =========================
  // PILIH MEMBER
  // =========================

  Future<void> _pilihMember() async {
    await _muatMember();

    if (!mounted) return;

    final controller = TextEditingController();

    final hasil = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final kata = controller.text.toLowerCase().trim();

            final memberTampil = _member.where((member) {
              final nama =
                  member['nama_pelanggan'].toString().toLowerCase();
              final kode =
                  member['kode_member'].toString().toLowerCase();

              return nama.contains(kata) || kode.contains(kata);
            }).toList();

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              title: const Text(
                'Pilih Pelanggan / Member',
                style: TextStyle(
                  color: darkBrown,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SizedBox(
                width: 400,
                height: 430,
                child: Column(
                  children: [
                    TextField(
                      controller: controller,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari nama atau kode member...',
                        prefixIcon: const Icon(Icons.search, color: brown),
                        filled: true,
                        fillColor: cream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: Colors.grey,
                        child: Icon(
                          Icons.person_outline,
                          color: Colors.white,
                        ),
                      ),
                      title: const Text(
                        'Pelanggan Umum',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text('Non-member'),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                      ),
                      onTap: () {
                        Navigator.pop(dialogContext, {'id': null});
                      },
                    ),
                    const Divider(),
                    Expanded(
                      child: memberTampil.isEmpty
                          ? const Center(
                              child: Text('Member tidak ditemukan.'),
                            )
                          : ListView.builder(
                              itemCount: memberTampil.length,
                              itemBuilder: (context, index) {
                                final member = memberTampil[index];

                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const CircleAvatar(
                                    backgroundColor: cream,
                                    child: Icon(
                                      Icons.card_membership,
                                      color: brown,
                                    ),
                                  ),
                                  title: Text(
                                    member['nama_pelanggan'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Kode: ${member['kode_member']}',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right,
                                    color: brown,
                                  ),
                                  onTap: () {
                                    Navigator.pop(
                                      dialogContext,
                                      {'id': member['id']},
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (hasil == null || !mounted) return;

    setState(() {
      _idMemberAktif = hasil['id'] as int?;
    });
  }

  String get _labelMemberAktif {
    if (_idMemberAktif == null) {
      return 'Pelanggan Umum (Non-member)';
    }

    final daftar = _member.where(
      (item) => item['id'] == _idMemberAktif,
    );

    if (daftar.isEmpty) return 'Pilih pelanggan';

    final member = daftar.first;

    return '${member['nama_pelanggan']} - ${member['kode_member']}';
  }

  // =========================
  // TAMBAH KASIR
  // =========================

  Future<void> _tambahKasir() async {
    final controller = TextEditingController();

    final nama = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Tambah Kasir Baru'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Kasir',
              hintText: 'Masukkan nama kasir',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final value = controller.text.trim();
                if (value.isEmpty) return;
                Navigator.pop(dialogContext, value);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (nama == null || nama.trim().isEmpty || !mounted) return;

    try {
      final namaBersih = nama.trim();

      final sudahAda = _karyawan.any(
        (item) =>
            item['nama_karyawan'].toString().toLowerCase() ==
            namaBersih.toLowerCase(),
      );

      if (sudahAda) {
        _pesan('Nama kasir tersebut sudah terdaftar.');
        return;
      }

      final kode =
          'BC-KSR-${DateTime.now().millisecondsSinceEpoch}';

      await DatabaseHelper.instance.insertKaryawan({
        'kode_karyawan': kode,
        'nama_karyawan': namaBersih,
        'pin_hash': 'tidak_digunakan',
        'peran': 'Kasir',
        'aktif': 1,
      });

      await _muatKaryawan();

      if (!mounted) return;

      final kasirBaru = _karyawan.firstWhere(
        (item) =>
            item['nama_karyawan'].toString().toLowerCase() ==
            namaBersih.toLowerCase(),
      );

      setState(() {
        _idKaryawanAktif = kasirBaru['id'] as int;
      });

      _pesan('Kasir $namaBersih berhasil ditambahkan.');
    } catch (e) {
      if (!mounted) return;
      _pesan('Gagal menambahkan kasir: $e');
    }
  }

  // =========================
  // FORMAT DAN PERHITUNGAN
  // =========================

  String _rupiah(num angka) {
    final nilai = angka.toInt().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $hasil';
  }

  double _hargaNormal(Map<String, dynamic> produk) {
    return (produk['harga_jual'] as num).toDouble();
  }

  double _persentaseDiskon(Map<String, dynamic> produk) {
    final diskon = (produk['diskon'] as num?)?.toDouble() ?? 0;
    return diskon.clamp(0, 50).toDouble();
  }

  double _hargaSetelahDiskon(Map<String, dynamic> produk) {
    final harga = _hargaNormal(produk);
    final diskon = _persentaseDiskon(produk);

    return harga - (harga * diskon / 100);
  }

  int get _totalItem {
    return _keranjang.values.fold(
      0,
      (total, item) => total + (item['jumlah'] as int),
    );
  }

  double get _subtotalNormal {
    return _keranjang.values.fold(0.0, (total, item) {
      final produk =
          Map<String, dynamic>.from(item['produk'] as Map);
      return total +
          _hargaNormal(produk) * (item['jumlah'] as int);
    });
  }

  double get _totalBelanja {
    return _keranjang.values.fold(0.0, (total, item) {
      final produk =
          Map<String, dynamic>.from(item['produk'] as Map);
      return total +
          _hargaSetelahDiskon(produk) * (item['jumlah'] as int);
    });
  }

  double get _totalDiskon => _subtotalNormal - _totalBelanja;

  List<Map<String, dynamic>> get _produkTampil {
    return _produk.where((produk) {
      final cocokKategori =
          _kategori == 'Semua' || produk['kategori'] == _kategori;

      final nama = produk['nama_produk'].toString().toLowerCase();
      final kode = produk['kode_produk'].toString().toLowerCase();
      final kata = _pencarian.toLowerCase();

      return cocokKategori &&
          (nama.contains(kata) || kode.contains(kata));
    }).toList();
  }

  void _pesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan)),
    );
  }

  String _formatTanggal(DateTime tanggal) {
    return '${tanggal.day.toString().padLeft(2, '0')}/'
        '${tanggal.month.toString().padLeft(2, '0')}/'
        '${tanggal.year} '
        '${tanggal.hour.toString().padLeft(2, '0')}:'
        '${tanggal.minute.toString().padLeft(2, '0')}';
  }

  String _nomorWhatsApp(String? nomorWa) {
    String nomor = (nomorWa ?? '').replaceAll(RegExp(r'[^0-9]'), '');

    if (nomor.startsWith('0')) {
      nomor = '62${nomor.substring(1)}';
    } else if (nomor.startsWith('8')) {
      nomor = '62$nomor';
    }

    return nomor;
  }

  bool _nomorWhatsAppValid(Map<String, dynamic>? member) {
    if (member == null) return false;

    final nomor = _nomorWhatsApp(
      member['nomor_wa']?.toString(),
    );

    return nomor.length >= 10;
  }

  // =========================
  // MEMBUAT TEKS STRUK
  // =========================

  String _buatTeksStruk({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required String namaPelanggan,
    required List<Map<String, dynamic>> detail,
    required double subtotal,
    required double diskon,
    required double total,
    required String metode,
    required double nominalBayar,
  }) {
    final totalItem = detail.fold<int>(
      0,
      (jumlah, item) =>
          jumlah + (item['kuantitas'] as num).toInt(),
    );

    final daftarPesanan = detail.map((item) {
      final nama = item['nama_produk'].toString();
      final jumlah = (item['kuantitas'] as num).toInt();
      final harga = item['harga'] as num;
      final subtotalItem = item['subtotal'] as num;

      return '$nama\n'
          '$jumlah x ${_rupiah(harga)} = ${_rupiah(subtotalItem)}';
    }).join('\n\n');

    final kembalian = nominalBayar - total;

    return '''
================================
          BOLON COFFEE
Jl. Kayutangi 2, Banjarmasin Utara
        WA: 085347346699
================================

No Faktur: $nomorFaktur
Tanggal: ${_formatTanggal(tanggal)}
Kasir: $namaKasir
Pelanggan: $namaPelanggan

--------------------------------
PESANAN
--------------------------------
$daftarPesanan

--------------------------------
Total Item: $totalItem Pcs
Subtotal: ${_rupiah(subtotal)}
Diskon: - ${_rupiah(diskon)}
Total Tagihan: ${_rupiah(total)}
Metode: ${metode.toUpperCase()}
Uang Bayar: ${_rupiah(nominalBayar)}
Kembalian: ${_rupiah(kembalian)}
================================

       TERIMA KASIH SUDAH
          BERKUNJUNG!

          BOLON COFFEE
================================
''';
  }

  Future<void> _salinStruk(String teks) async {
    try {
      await Clipboard.setData(ClipboardData(text: teks));

      if (mounted) {
        _pesan('Struk berhasil disalin.');
      }
    } catch (e) {
      if (mounted) {
        _pesan('Gagal menyalin struk: $e');
      }
    }
  }

  // =========================
  // KERANJANG
  // =========================

  void _tambahProduk(Map<String, dynamic> produk) {
    final id = produk['id'] as int;
    final stok = (produk['stok'] as num).toInt();
    final jumlah = _keranjang[id]?['jumlah'] as int? ?? 0;

    if (stok <= jumlah) {
      _pesan('Stok ${produk['nama_produk']} tidak mencukupi.');
      return;
    }

    setState(() {
      if (_keranjang.containsKey(id)) {
        _keranjang[id]!['jumlah'] = jumlah + 1;
        _keranjang[id]!['produk'] =
            Map<String, dynamic>.from(produk);
      } else {
        _keranjang[id] = {
          'produk': Map<String, dynamic>.from(produk),
          'jumlah': 1,
        };
      }
    });
  }

  void _ubahJumlah(int id, int perubahan) {
    final item = _keranjang[id];

    if (item == null) return;

    final jumlahBaru = (item['jumlah'] as int) + perubahan;

    if (jumlahBaru <= 0) {
      setState(() => _keranjang.remove(id));
      return;
    }

    final produk =
        Map<String, dynamic>.from(item['produk'] as Map);
    final stok = (produk['stok'] as num).toInt();

    if (jumlahBaru > stok) {
      _pesan('Jumlah melebihi stok tersedia.');
      return;
    }

    setState(() {
      item['jumlah'] = jumlahBaru;
    });
  }

  // =========================
  // PEMBAYARAN
  // =========================

  Future<void> _prosesPembayaran() async {
    if (_keranjang.isEmpty || _menyimpan) {
      _pesan('Keranjang masih kosong.');
      return;
    }

    if (_idKaryawanAktif == null) {
      _pesan('Silakan pilih kasir terlebih dahulu.');
      return;
    }

    final pembayaran = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return _DialogPembayaran(
          total: _totalBelanja,
          rupiah: _rupiah,
        );
      },
    );

    if (pembayaran == null || !mounted) return;

    await _simpanPembayaran(
      metode: pembayaran['metode'] as String,
      nominalBayar: pembayaran['nominal'] as double,
    );
  }

  // =========================
  // SIMPAN TRANSAKSI
  // =========================

  Future<void> _simpanPembayaran({
    required String metode,
    required double nominalBayar,
  }) async {
    if (_menyimpan) return;

    if (_idKaryawanAktif == null) {
      _pesan('Silakan pilih kasir terlebih dahulu.');
      return;
    }

    try {
      final produkTerbaru =
          await DatabaseHelper.instance.getProduk();

      if (!mounted) return;

      final daftarTerbaru = {
        for (final item in produkTerbaru) item['id'] as int: item,
      };

      for (final entry in _keranjang.entries) {
        final produk = daftarTerbaru[entry.key];

        if (produk == null) {
          _pesan('Salah satu produk dalam keranjang sudah dihapus.');
          await _muatProduk();
          return;
        }

        final stok = (produk['stok'] as num).toInt();
        final jumlah = entry.value['jumlah'] as int;

        if (stok < jumlah) {
          _pesan(
            'Stok ${produk['nama_produk']} tidak mencukupi. '
            'Stok tersedia: $stok.',
          );
          await _muatProduk();
          return;
        }

        entry.value['produk'] =
            Map<String, dynamic>.from(produk);
      }
    } catch (e) {
      _pesan('Gagal memeriksa stok terbaru: $e');
      return;
    }

    final subtotal = _subtotalNormal;
    final diskon = _totalDiskon;
    final total = _totalBelanja;

    if (nominalBayar < total) {
      _pesan('Nominal pembayaran masih kurang.');
      return;
    }

    final kasirTerpilih = _karyawan.where(
      (item) => item['id'] == _idKaryawanAktif,
    );

    if (kasirTerpilih.isEmpty) {
      _pesan('Data kasir tidak ditemukan. Silakan pilih kasir kembali.');
      await _muatKaryawan();
      return;
    }

    final namaKasir =
        kasirTerpilih.first['nama_karyawan'].toString();

    final memberTerpilih = _idMemberAktif == null
        ? null
        : _member.where(
            (item) => item['id'] == _idMemberAktif,
          ).firstOrNull;

    setState(() => _menyimpan = true);

    final sekarang = DateTime.now();

    final nomorFaktur =
        'BC-${sekarang.year}'
        '${sekarang.month.toString().padLeft(2, '0')}'
        '${sekarang.day.toString().padLeft(2, '0')}-'
        '${sekarang.hour.toString().padLeft(2, '0')}'
        '${sekarang.minute.toString().padLeft(2, '0')}'
        '${sekarang.second.toString().padLeft(2, '0')}'
        '${sekarang.millisecond.toString().padLeft(3, '0')}';

    final detail = _keranjang.values.map((item) {
      final produk =
          Map<String, dynamic>.from(item['produk'] as Map);
      final jumlah = item['jumlah'] as int;
      final hargaNormal = _hargaNormal(produk);
      final diskonPersen = _persentaseDiskon(produk);
      final harga = _hargaSetelahDiskon(produk);

      return {
        'id_produk': produk['id'],
        'nama_produk': produk['nama_produk'],
        'harga_normal': hargaNormal,
        'diskon_persen': diskonPersen,
        'harga': harga,
        'kuantitas': jumlah,
        'subtotal': harga * jumlah,
      };
    }).toList();

    final dataTransaksi = {
      'nomor_faktur': nomorFaktur,
      'tanggal_transaksi': sekarang.toIso8601String(),
      'id_karyawan': _idKaryawanAktif,
      'id_pelanggan': _idMemberAktif,
      'subtotal': subtotal,
      'diskon': diskon,
      'total': total,
      'metode_pembayaran': metode,
      'nominal_bayar': nominalBayar,
      'kembalian': nominalBayar - total,
      'status': 'Selesai',
      'catatan': null,
    };

    try {
      await DatabaseHelper.instance.simpanTransaksi(
        transaksi: dataTransaksi,
        detail: detail,
      );

      if (!mounted) return;

      setState(() {
        _keranjang.clear();
        _menyimpan = false;
      });

      _tampilkanTransaksiBerhasil(
        nomorFaktur: nomorFaktur,
        tanggal: sekarang,
        namaKasir: namaKasir,
        detail: detail,
        subtotal: subtotal,
        diskon: diskon,
        total: total,
        metode: metode,
        nominalBayar: nominalBayar,
        member: memberTerpilih,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _menyimpan = false);
      _pesan('Transaksi gagal: $e');

      await _muatProduk();
    }
  }

  // =========================
  // CETAK STRUK THERMAL
  // =========================

  Future<void> _cetakStrukThermal({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required List<Map<String, dynamic>> detail,
    required double subtotal,
    required double diskon,
    required double total,
    required String metode,
    required double nominalBayar,
    required String namaPelanggan,
  }) async {
    try {
      final printers = await StrukHelper.daftarPrinter();

      if (!mounted) return;

      if (printers.isEmpty) {
        _pesan(
          'Printer belum ditemukan. Pasangkan printer melalui pengaturan Bluetooth perangkat terlebih dahulu.',
        );
        return;
      }

      final BluetoothInfo? printer =
          await showDialog<BluetoothInfo>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Pilih Printer Thermal'),
            content: SizedBox(
              width: 350,
              child: ListView(
                shrinkWrap: true,
                children: printers.map((printer) {
                  return ListTile(
                    leading: const Icon(Icons.print, color: brown),
                    title: Text(printer.name),
                    subtitle: Text(printer.macAdress),
                    onTap: () {
                      Navigator.pop(dialogContext, printer);
                    },
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
            ],
          );
        },
      );

      if (printer == null || !mounted) return;

      _pesan('Menghubungkan ke ${printer.name}...');

      final terhubung = await StrukHelper.hubungkanPrinter(
        printer.macAdress,
      );

      if (!terhubung) {
        if (mounted) _pesan('Gagal menghubungkan printer.');
        return;
      }

      await StrukHelper.cetakStruk(
        nomorFaktur: nomorFaktur,
        tanggal: tanggal,
        namaKasir: namaKasir,
        detail: detail,
        subtotal: subtotal,
        diskon: diskon,
        total: total,
        metode: metode,
        nominalBayar: nominalBayar,
        namaPelanggan: namaPelanggan,
      );

      if (mounted) _pesan('Struk berhasil dicetak!');
    } catch (e) {
      if (mounted) _pesan('Gagal mencetak struk: $e');
    }
  }

  // =========================
  // PREVIEW STRUK
  // =========================

  void _tampilkanTransaksiBerhasil({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required List<Map<String, dynamic>> detail,
    required double subtotal,
    required double diskon,
    required double total,
    required String metode,
    required double nominalBayar,
    Map<String, dynamic>? member,
  }) {
    final namaPelanggan =
        member?['nama_pelanggan']?.toString() ?? 'Pelanggan Umum';

    final teksStruk = _buatTeksStruk(
      nomorFaktur: nomorFaktur,
      tanggal: tanggal,
      namaKasir: namaKasir,
      namaPelanggan: namaPelanggan,
      detail: detail,
      subtotal: subtotal,
      diskon: diskon,
      total: total,
      metode: metode,
      nominalBayar: nominalBayar,
    );

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                    size: 48,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Transaksi Berhasil!',
                    style: TextStyle(
                      color: darkBrown,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          teksStruk,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 11,
                            height: 1.35,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _salinStruk(teksStruk),
                      icon: const Icon(Icons.copy),
                      label: const Text('Salin Struk'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: darkBrown,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  if (_nomorWhatsAppValid(member))
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          _kirimWhatsApp(
                            nomorWa: member!['nomor_wa'].toString(),
                            teksStruk: teksStruk,
                          );
                        },
                        icon: const Icon(Icons.chat),
                        label: const Text('Kirim WhatsApp'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _cetakStrukThermal(
                          nomorFaktur: nomorFaktur,
                          tanggal: tanggal,
                          namaKasir: namaKasir,
                          detail: detail,
                          subtotal: subtotal,
                          diskon: diskon,
                          total: total,
                          metode: metode,
                          nominalBayar: nominalBayar,
                          namaPelanggan: namaPelanggan,
                        );
                      },
                      icon: const Icon(Icons.print),
                      label: const Text('Cetak 58mm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () {
                        Navigator.pop(dialogContext);

                        if (!mounted) return;

                        setState(() {
                          _idMemberAktif = null;
                        });
                      },
                      child: const Text('Transaksi Baru'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================
  // KIRIM STRUK WHATSAPP
  // =========================

  Future<void> _kirimWhatsApp({
    required String nomorWa,
    required String teksStruk,
  }) async {
    final nomor = _nomorWhatsApp(nomorWa);

    if (nomor.length < 10) {
      _pesan('Nomor WhatsApp member tidak valid.');
      return;
    }

    final pesan = '$teksStruk\n'
        'Terima kasih telah menjadi member BOLON COFFEE!\n'
        'Selamat menikmati kopi Anda. ☕';

    final uri = Uri.parse(
      'https://wa.me/$nomor?text=${Uri.encodeComponent(pesan)}',
    );

    try {
      final berhasil = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!berhasil && mounted) {
        _pesan('WhatsApp tidak dapat dibuka.');
      }
    } catch (e) {
      if (mounted) _pesan('Gagal membuka WhatsApp: $e');
    }
  }

  // =========================
  // KERANJANG BELANJA
  // =========================

  void _bukaKeranjang() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.72,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Keranjang Belanja',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: darkBrown,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const Divider(),
                    Expanded(
                      child: _keranjang.isEmpty
                          ? const Center(
                              child: Text('Keranjang masih kosong'),
                            )
                          : ListView(
                              children: _keranjang.entries.map((entry) {
                                final id = entry.key;
                                final item = entry.value;
                                final produk =
                                    Map<String, dynamic>.from(
                                  item['produk'] as Map,
                                );
                                final jumlah = item['jumlah'] as int;

                                final hargaNormal = _hargaNormal(produk);
                                final harga =
                                    _hargaSetelahDiskon(produk);
                                final diskon =
                                    _persentaseDiskon(produk);

                                return Card(
                                  color: Colors.white,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          produk['nama_produk'].toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        if (diskon > 0)
                                          Text(
                                            _rupiah(hargaNormal),
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                        Row(
                                          children: [
                                            Text(
                                              _rupiah(harga),
                                              style: const TextStyle(
                                                color: brown,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            if (diskon > 0) ...[
                                              const SizedBox(width: 8),
                                              Text(
                                                'Diskon ${diskon.toStringAsFixed(0)}%',
                                                style: const TextStyle(
                                                  color: Colors.red,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            IconButton(
                                              onPressed: () {
                                                _ubahJumlah(id, -1);
                                                setModalState(() {});
                                              },
                                              icon: const Icon(
                                                Icons.remove_circle_outline,
                                              ),
                                            ),
                                            Text('$jumlah'),
                                            IconButton(
                                              onPressed: () {
                                                _ubahJumlah(id, 1);
                                                setModalState(() {});
                                              },
                                              icon: const Icon(
                                                Icons.add_circle_outline,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          'Subtotal: ${_rupiah(harga * jumlah)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
                    const Divider(),
                    if (_totalDiskon > 0) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal Normal'),
                          Text(_rupiah(_subtotalNormal)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Diskon',
                            style: TextStyle(color: Colors.red),
                          ),
                          Text(
                            '- ${_rupiah(_totalDiskon)}',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Belanja',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _rupiah(_totalBelanja),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: brown,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _keranjang.isEmpty || _menyimpan
                            ? null
                            : () {
                                Navigator.pop(sheetContext);
                                _prosesPembayaran();
                              },
                        icon: const Icon(Icons.payment),
                        label: const Text('Lanjut Pembayaran'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brown,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================
  // TAMPILAN HALAMAN KASIR
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: brown,
        foregroundColor: Colors.white,
        title: const Text(
          'Transaksi Kasir',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: _idKaryawanAktif,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Nama Kasir',
                            prefixIcon: const Icon(
                              Icons.person,
                              color: brown,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          hint: const Text('Pilih nama kasir'),
                          items: _karyawan.map((karyawan) {
                            return DropdownMenuItem<int>(
                              value: karyawan['id'] as int,
                              child: Text(
                                karyawan['nama_karyawan'].toString(),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _idKaryawanAktif = value;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _tambahKasir,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: darkBrown,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Icon(Icons.person_add),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: InkWell(
                    onTap: _pilihMember,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Pelanggan / Member',
                        prefixIcon: const Icon(
                          Icons.card_membership,
                          color: brown,
                        ),
                        suffixIcon: const Icon(
                          Icons.search,
                          color: brown,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        _labelMemberAktif,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: darkBrown,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() => _pencarian = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari nama atau kode produk...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 45,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: _kategoriList.map((kategori) {
                      final aktif = _kategori == kategori;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(kategori),
                          selected: aktif,
                          selectedColor: brown,
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: aktif ? Colors.white : darkBrown,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) {
                            setState(() => _kategori = kategori);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: _produkTampil.isEmpty
                      ? const Center(
                          child: Text('Produk tidak ditemukan'),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.58,
                          ),
                          itemCount: _produkTampil.length,
                          itemBuilder: (context, index) {
                            final produk = _produkTampil[index];
                            final stok =
                                (produk['stok'] as num).toInt();
                            final id = produk['id'] as int;
                            final jumlah =
                                _keranjang[id]?['jumlah'] as int? ?? 0;

                            final hargaNormal = _hargaNormal(produk);
                            final hargaDiskon =
                                _hargaSetelahDiskon(produk);
                            final diskon =
                                _persentaseDiskon(produk);

                            final bisaDitambahkan = stok > jumlah;

                            return Card(
                              color: Colors.white,
                              elevation: 2,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: InkWell(
                                onTap: bisaDitambahkan
                                    ? () => _tambahProduk(produk)
                                    : () {
                                        _pesan(
                                          'Stok ${produk['nama_produk']} tidak mencukupi.',
                                        );
                                      },
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _gambarProduk(produk),
                                      const SizedBox(height: 8),
                                      Text(
                                        produk['nama_produk'].toString(),
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: darkBrown,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      if (diskon > 0)
                                        Text(
                                          _rupiah(hargaNormal),
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 11,
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                      Text(
                                        _rupiah(hargaDiskon),
                                        style: const TextStyle(
                                          color: brown,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (diskon > 0)
                                        Text(
                                          'Diskon ${diskon.toStringAsFixed(0)}%',
                                          style: const TextStyle(
                                            color: Colors.red,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      const SizedBox(height: 5),
                                      Text(
                                        'Stok: $stok',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: stok > 0
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: bisaDitambahkan
                                              ? brown
                                              : Colors.grey.shade300,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          bisaDitambahkan
                                              ? 'Tambah'
                                              : 'Stok Habis',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: bisaDitambahkan
                                                ? Colors.white
                                                : Colors.grey.shade600,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$_totalItem item dalam keranjang'),
                  const SizedBox(height: 4),
                  Text(
                    _rupiah(_totalBelanja),
                    style: const TextStyle(
                      color: darkBrown,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  if (_totalDiskon > 0)
                    Text(
                      'Hemat ${_rupiah(_totalDiskon)}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
            ElevatedButton.icon(
              onPressed: _keranjang.isEmpty || _menyimpan
                  ? null
                  : _bukaKeranjang,
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Keranjang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================
// DIALOG PEMBAYARAN
// =====================================

class _DialogPembayaran extends StatefulWidget {
  final double total;
  final String Function(num) rupiah;

  const _DialogPembayaran({
    required this.total,
    required this.rupiah,
  });

  @override
  State<_DialogPembayaran> createState() =>
      _DialogPembayaranState();
}

class _DialogPembayaranState extends State<_DialogPembayaran> {
  String _metode = 'Tunai';

  late final TextEditingController _bayarController;

  @override
  void initState() {
    super.initState();

    _bayarController = TextEditingController(
      text: widget.total.toInt().toString(),
    );
  }

  @override
  void dispose() {
    _bayarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nominal = double.tryParse(_bayarController.text) ?? 0;
    final kembalian = nominal - widget.total;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text('Pembayaran'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Total yang harus dibayar'),
            const SizedBox(height: 5),
            Text(
              widget.rupiah(widget.total),
              style: const TextStyle(
                fontSize: 22,
                color: Color(0xFF795548),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            const Text('Metode Pembayaran'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _metode,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
              items: ['Tunai', 'QRIS', 'Transfer'].map((metode) {
                return DropdownMenuItem(
                  value: metode,
                  child: Text(metode),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  _metode = value;

                  if (_metode != 'Tunai') {
                    _bayarController.text =
                        widget.total.toInt().toString();
                  }
                });
              },
            ),
            const SizedBox(height: 15),
            const Text('Nominal Pembayaran'),
            const SizedBox(height: 8),
            TextField(
              controller: _bayarController,
              keyboardType: TextInputType.number,
              enabled: _metode == 'Tunai',
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
                hintText: 'Masukkan nominal',
              ),
            ),
            const SizedBox(height: 15),
            if (_metode == 'Tunai')
              Text(
                kembalian >= 0
                    ? 'Kembalian: ${widget.rupiah(kembalian)}'
                    : 'Kurang: ${widget.rupiah(kembalian.abs())}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: kembalian >= 0 ? Colors.green : Colors.red,
                ),
              )
            else
              const Text(
                'Nominal pembayaran mengikuti total transaksi.',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: nominal < widget.total
              ? null
              : () {
                  Navigator.pop(
                    context,
                    {
                      'metode': _metode,
                      'nominal': nominal,
                    },
                  );
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF795548),
            foregroundColor: Colors.white,
          ),
          child: const Text('Bayar'),
        ),
      ],
    );
  }
}
