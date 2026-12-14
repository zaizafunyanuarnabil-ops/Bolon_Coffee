
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../database/database_helper.dart';

class LaporanPenjualanPage extends StatefulWidget {
  const LaporanPenjualanPage({super.key});

  @override
  State<LaporanPenjualanPage> createState() =>
      _LaporanPenjualanPageState();
}

class _LaporanPenjualanPageState
    extends State<LaporanPenjualanPage> {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);

  bool loading = true;
  bool exporting = false;
  bool _sedangMemuat = false;

  String periode = 'Hari Ini';

  List<Map<String, dynamic>> semuaTransaksi = [];
  List<Map<String, dynamic>> transaksiTampil = [];

  double totalOmzet = 0;
  int jumlahTransaksi = 0;
  int totalItem = 0;

  final List<String> pilihanPeriode = [
    'Hari Ini',
    '7 Hari',
    'Bulan Ini',
    'Semua',
  ];

  @override
  void initState() {
    super.initState();

    DatabaseHelper.perubahanData.addListener(_onPerubahanData);

    _muatTransaksi();
  }

  // =====================================================
  // SINKRONISASI OTOMATIS
  // =====================================================

  void _onPerubahanData() {
    if (!mounted || _sedangMemuat) return;

    _muatTransaksi();
  }

  @override
  void dispose() {
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);
    super.dispose();
  }

  // =====================================================
  // FORMAT ANGKA DAN TANGGAL
  // =====================================================

  String rupiah(num angka) {
    final nilai = angka.round().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$hasil';
  }

  double angka(dynamic nilai) {
    if (nilai is num) return nilai.toDouble();

    return double.tryParse(nilai.toString()) ?? 0;
  }

  String formatTanggal(dynamic nilai) {
    final tanggal = DateTime.tryParse(nilai.toString());

    if (tanggal == null) return '-';

    final t = tanggal.toLocal();

    return '${t.day.toString().padLeft(2, '0')}/'
        '${t.month.toString().padLeft(2, '0')}/'
        '${t.year} '
        '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  String _namaFilePdf() {
    final sekarang = DateTime.now();

    final tanggal =
        '${sekarang.year}'
        '${sekarang.month.toString().padLeft(2, '0')}'
        '${sekarang.day.toString().padLeft(2, '0')}';

    return 'laporan_penjualan_bolon_coffee_$tanggal.pdf';
  }

  // =====================================================
  // MEMUAT TRANSAKSI
  // =====================================================

  Future<void> _muatTransaksi() async {
    if (!mounted || _sedangMemuat) return;

    _sedangMemuat = true;

    setState(() => loading = true);

    try {
      final hasil =
          await DatabaseHelper.instance.getTransaksi();

      semuaTransaksi = hasil;

      await _terapkanFilter();
    } catch (e) {
      if (!mounted) return;

      setState(() => loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat laporan: $e'),
        ),
      );
    } finally {
      _sedangMemuat = false;
    }
  }

  // =====================================================
  // FILTER PERIODE DAN PERHITUNGAN LAPORAN
  // =====================================================

  Future<void> _terapkanFilter() async {
    final sekarang = DateTime.now();

    final hariIni = DateTime(
      sekarang.year,
      sekarang.month,
      sekarang.day,
    );

    final awalMinggu =
        hariIni.subtract(const Duration(days: 6));

    final hasil = semuaTransaksi.where((item) {
      if (item['status'] != 'Selesai') return false;

      final tanggal = DateTime.tryParse(
        item['tanggal_transaksi'].toString(),
      );

      if (tanggal == null) return false;

      final tanggalTransaksi = DateTime(
        tanggal.year,
        tanggal.month,
        tanggal.day,
      );

      switch (periode) {
        case 'Hari Ini':
          return tanggalTransaksi == hariIni;

        case '7 Hari':
          return !tanggalTransaksi.isBefore(awalMinggu) &&
              !tanggalTransaksi.isAfter(hariIni);

        case 'Bulan Ini':
          return tanggal.year == sekarang.year &&
              tanggal.month == sekarang.month;

        case 'Semua':
          return true;

        default:
          return true;
      }
    }).toList();

    double omzet = 0;
    int itemTerjual = 0;

    for (final transaksi in hasil) {
      omzet += angka(transaksi['total']);

      final id = (transaksi['id'] as num).toInt();

      final detail = await DatabaseHelper.instance
          .getDetailTransaksi(id);

      for (final produk in detail) {
        itemTerjual +=
            (produk['kuantitas'] as num?)?.toInt() ?? 0;
      }
    }

    if (!mounted) return;

    setState(() {
      transaksiTampil = hasil;
      totalOmzet = omzet;
      jumlahTransaksi = hasil.length;
      totalItem = itemTerjual;
      loading = false;
    });
  }

  // =====================================================
  // MEMBUAT DOKUMEN PDF
  // =====================================================

  Future<Uint8List> _buatPdf() async {
    final pdf = pw.Document();

    final List<Map<String, dynamic>> dataLengkap = [];

    for (final transaksi in transaksiTampil) {
      final id = (transaksi['id'] as num).toInt();

      final detail = await DatabaseHelper.instance
          .getDetailTransaksi(id);

      dataLengkap.add({
        'transaksi': transaksi,
        'detail': detail,
      });
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(35),
        header: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 10),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(
                  color: PdfColors.brown,
                  width: 1.5,
                ),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment:
                  pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'BOLON COFFEE',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.brown800,
                  ),
                ),
                pw.Text(
                  'LAPORAN PENJUALAN',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          );
        },
        footer: (context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 10),
            child: pw.Text(
              'Halaman ${context.pageNumber} dari ${context.pagesCount}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
              ),
            ),
          );
        },
        build: (context) {
          return [
            pw.SizedBox(height: 20),

            pw.Center(
              child: pw.Text(
                'LAPORAN PENJUALAN',
                style: pw.TextStyle(
                  fontSize: 19,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.brown800,
                ),
              ),
            ),

            pw.SizedBox(height: 5),

            pw.Center(
              child: pw.Text(
                'BOLON COFFEE',
                style: const pw.TextStyle(fontSize: 12),
              ),
            ),

            pw.SizedBox(height: 18),

            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.brown50,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment:
                    pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Periode Laporan: $periode',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 5),
                  pw.Text(
                    'Tanggal Cetak: ${formatTanggal(DateTime.now().toIso8601String())}',
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 18),

            pw.Text(
              'RINGKASAN PENJUALAN',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.brown800,
              ),
            ),

            pw.SizedBox(height: 8),

            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey300,
              ),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.brown100,
                  ),
                  children: [
                    _selPdf('Total Omzet'),
                    _selPdf('Jumlah Transaksi'),
                    _selPdf('Item Terjual'),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _selPdf(rupiah(totalOmzet)),
                    _selPdf('$jumlahTransaksi'),
                    _selPdf('$totalItem'),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 22),

            pw.Text(
              'RINCIAN TRANSAKSI',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.brown800,
              ),
            ),

            pw.SizedBox(height: 10),

            if (dataLengkap.isEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                child: pw.Center(
                  child: pw.Text(
                    'Belum ada transaksi pada periode ini.',
                  ),
                ),
              ),

            ...dataLengkap.map((data) {
              final transaksi =
                  data['transaksi'] as Map<String, dynamic>;

              final detail =
                  data['detail'] as List<Map<String, dynamic>>;

              final List<pw.TableRow> barisProduk = [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColors.brown100,
                  ),
                  children: [
                    _selPdf('Produk'),
                    _selPdf('Qty'),
                    _selPdf('Subtotal'),
                  ],
                ),
              ];

              for (final produk in detail) {
                barisProduk.add(
                  pw.TableRow(
                    children: [
                      _selPdf(
                        produk['nama_produk']?.toString() ?? '-',
                      ),
                      _selPdf(
                        produk['kuantitas']?.toString() ?? '0',
                      ),
                      _selPdf(
                        rupiah(angka(produk['subtotal'])),
                      ),
                    ],
                  ),
                );
              }

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 15),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: PdfColors.grey400,
                  ),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment:
                      pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'No. Faktur: ${transaksi['nomor_faktur'] ?? '-'}',
                      style: pw.TextStyle(
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),

                    pw.SizedBox(height: 4),

                    pw.Text(
                      'Tanggal: ${formatTanggal(transaksi['tanggal_transaksi'])}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),

                    pw.Text(
                      'Kasir: ${transaksi['nama_karyawan'] ?? '-'}',
                      style: const pw.TextStyle(fontSize: 9),
                    ),

                    pw.SizedBox(height: 8),

                    pw.Table(
                      border: pw.TableBorder.all(
                        color: PdfColors.grey300,
                      ),
                      columnWidths: {
                        0: const pw.FlexColumnWidth(3),
                        1: const pw.FlexColumnWidth(1),
                        2: const pw.FlexColumnWidth(2),
                      },
                      children: barisProduk,
                    ),

                    pw.SizedBox(height: 8),

                    pw.Align(
                      alignment: pw.Alignment.centerRight,
                      child: pw.Column(
                        crossAxisAlignment:
                            pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Subtotal: ${rupiah(angka(transaksi['subtotal']))}',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                          pw.Text(
                            'Diskon: ${rupiah(angka(transaksi['diskon']))}',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'TOTAL: ${rupiah(angka(transaksi['total']))}',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.brown800,
                            ),
                          ),
                          pw.Text(
                            'Pembayaran: ${transaksi['metode_pembayaran'] ?? '-'}',
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),

            pw.SizedBox(height: 15),

            pw.Divider(color: PdfColors.brown),

            pw.Center(
              child: pw.Text(
                'Terima kasih telah berkunjung ke BOLON COFFEE!',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.brown800,
                ),
              ),
            ),
          ];
        },
      ),
    );

    return Uint8List.fromList(await pdf.save());
  }

  pw.Widget _selPdf(String teks) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Text(
        teks,
        style: const pw.TextStyle(fontSize: 9),
      ),
    );
  }

  // =====================================================
  // CETAK DAN SIMPAN PDF
  // =====================================================

  Future<void> _prosesPdf({required bool cetak}) async {
    if (exporting || !mounted) return;

    setState(() => exporting = true);

    try {
      final bytes = await _buatPdf();

      if (!mounted) return;

      if (cetak) {
        await Printing.layoutPdf(
          onLayout: (format) async => bytes,
          name: _namaFilePdf(),
        );
      } else {
        await Printing.sharePdf(
          bytes: bytes,
          filename: _namaFilePdf(),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => exporting = false);
      }
    }
  }

  // =====================================================
  // DETAIL TRANSAKSI
  // =====================================================

  Future<void> _lihatDetail(
    Map<String, dynamic> transaksi,
  ) async {
    final id = (transaksi['id'] as num).toInt();

    try {
      final detail = await DatabaseHelper.instance
          .getDetailTransaksi(id);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: cream,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              'Detail Transaksi',
              style: TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Faktur: ${transaksi['nomor_faktur']}',
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Tanggal: ${formatTanggal(transaksi['tanggal_transaksi'])}',
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Kasir: ${transaksi['nama_karyawan'] ?? '-'}',
                    ),
                    const Divider(height: 25),
                    const Text(
                      'Pesanan',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: darkBrown,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...detail.map((produk) {
                      final nama =
                          produk['nama_produk'] ?? '-';

                      final qty = produk['kuantitas'] ?? 0;

                      final subtotal =
                          angka(produk['subtotal']);

                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text('$nama x$qty'),
                            ),
                            Text(rupiah(subtotal)),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 20),
                    _barisDetail(
                      'Subtotal',
                      rupiah(angka(transaksi['subtotal'])),
                    ),
                    _barisDetail(
                      'Diskon',
                      rupiah(angka(transaksi['diskon'])),
                    ),
                    _barisDetail(
                      'Total',
                      rupiah(angka(transaksi['total'])),
                      bold: true,
                    ),
                    _barisDetail(
                      'Pembayaran',
                      transaksi['metode_pembayaran'] ?? '-',
                    ),
                    _barisDetail(
                      'Nominal Bayar',
                      rupiah(angka(transaksi['nominal_bayar'])),
                    ),
                    _barisDetail(
                      'Kembalian',
                      rupiah(angka(transaksi['kembalian'])),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Tutup',
                  style: TextStyle(color: brown),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka detail: $e'),
        ),
      );
    }
  }

  Widget _barisDetail(
    String label,
    String nilai, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            nilai,
            style: TextStyle(
              color: darkBrown,
              fontWeight:
                  bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU RINGKASAN
  // =====================================================

  Widget _kartuRingkasan(
    String judul,
    String nilai,
    IconData ikon,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.brown.withValues(alpha: 0.07),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, color: brown, size: 27),
            const SizedBox(height: 10),
            Text(
              judul,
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
                nilai,
                style: const TextStyle(
                  color: darkBrown,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // TAMPILAN HALAMAN
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        iconTheme: const IconThemeData(color: darkBrown),
        title: const Text(
          'Laporan Penjualan',
          style: TextStyle(
            color: darkBrown,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loading || exporting
                ? null
                : _muatTransaksi,
            icon: const Icon(
              Icons.refresh,
              color: brown,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: brown,
        onRefresh: _muatTransaksi,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'Rekap Penjualan BOLON COFFEE',
              style: TextStyle(
                color: darkBrown,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pantau performa penjualan coffee shop kamu.',
              style: TextStyle(color: Colors.brown),
            ),
            const SizedBox(height: 22),
            const Text(
              'Pilih Periode',
              style: TextStyle(
                color: darkBrown,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: pilihanPeriode.map((pilihan) {
                final aktif = periode == pilihan;

                return ChoiceChip(
                  label: Text(pilihan),
                  selected: aktif,
                  selectedColor: brown,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: aktif ? Colors.white : darkBrown,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: loading || exporting
                      ? null
                      : (_) async {
                          setState(() {
                            periode = pilihan;
                            loading = true;
                          });

                          await _terapkanFilter();
                        },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            if (loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: CircularProgressIndicator(
                    color: brown,
                  ),
                ),
              )
            else ...[
              Row(
                children: [
                  _kartuRingkasan(
                    'Total Omzet',
                    rupiah(totalOmzet),
                    Icons.payments_outlined,
                  ),
                  const SizedBox(width: 10),
                  _kartuRingkasan(
                    'Transaksi',
                    jumlahTransaksi.toString(),
                    Icons.receipt_long_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _kartuRingkasan(
                    'Item Terjual',
                    totalItem.toString(),
                    Icons.shopping_bag_outlined,
                  ),
                  const SizedBox(width: 10),
                  _kartuRingkasan(
                    'Periode',
                    periode,
                    Icons.calendar_month_outlined,
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: exporting
                          ? null
                          : () => _prosesPdf(cetak: true),
                      icon: const Icon(
                        Icons.print,
                        color: Colors.white,
                      ),
                      label: const Text('Cetak PDF'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: brown,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: exporting
                          ? null
                          : () => _prosesPdf(cetak: false),
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('Simpan PDF'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: brown,
                        side: const BorderSide(color: brown),
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              if (exporting) ...[
                const SizedBox(height: 12),
                const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(color: brown),
                      SizedBox(height: 8),
                      Text(
                        'Sedang menyiapkan laporan PDF...',
                        style: TextStyle(color: darkBrown),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 25),

              const Text(
                'Daftar Transaksi',
                style: TextStyle(
                  color: darkBrown,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              if (transaksiTampil.isEmpty)
                Container(
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        color: Colors.brown,
                        size: 45,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Belum ada transaksi pada periode ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.brown),
                      ),
                    ],
                  ),
                )
              else
                ...transaksiTampil.map((transaksi) {
                  return Card(
                    color: Colors.white,
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(13),
                      leading: CircleAvatar(
                        backgroundColor: cream,
                        child: const Icon(
                          Icons.receipt_long,
                          color: brown,
                        ),
                      ),
                      title: Text(
                        transaksi['nomor_faktur'].toString(),
                        style: const TextStyle(
                          color: darkBrown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${formatTanggal(transaksi['tanggal_transaksi'])}\n'
                          'Kasir: ${transaksi['nama_karyawan'] ?? '-'}',
                        ),
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            rupiah(angka(transaksi['total'])),
                            style: const TextStyle(
                              color: brown,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Icon(
                            Icons.chevron_right,
                            color: brown,
                          ),
                        ],
                      ),
                      onTap: () => _lihatDetail(transaksi),
                    ),
                  );
                }),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
