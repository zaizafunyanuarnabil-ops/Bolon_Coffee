import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StrukHelper {
  // Format mata uang Rupiah.
  static String _rupiah(num angka) {
    final nilai = angka.toInt().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $hasil';
  }

  // Format tanggal dan waktu.
  static String _tanggal(DateTime tanggal) {
    String duaDigit(int angka) =>
        angka.toString().padLeft(2, '0');

    return '${duaDigit(tanggal.day)}/'
        '${duaDigit(tanggal.month)}/'
        '${tanggal.year} '
        '${duaDigit(tanggal.hour)}:'
        '${duaDigit(tanggal.minute)}';
  }

  // Garis pembatas atas dan bawah.
  static pw.Widget _garis() {
    return pw.Text(
      '================================',
      textAlign: pw.TextAlign.center,
      style: const pw.TextStyle(fontSize: 9),
    );
  }

  // Garis pembatas antarbagian.
  static pw.Widget _pemisah() {
    return pw.Text(
      '--------------------------------',
      textAlign: pw.TextAlign.center,
      style: const pw.TextStyle(fontSize: 9),
    );
  }

  // Baris informasi kiri dan kanan.
  static pw.Widget _baris(
    String kiri,
    String kanan, {
    double fontSize = 9,
    bool bold = false,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Expanded(
          child: pw.Text(
            kiri,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold
                  ? pw.FontWeight.bold
                  : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Text(
          kanan,
          textAlign: pw.TextAlign.right,
          style: pw.TextStyle(
            fontSize: fontSize,
            fontWeight: bold
                ? pw.FontWeight.bold
                : pw.FontWeight.normal,
          ),
        ),
      ],
    );
  }

  // Fungsi utama cetak struk.
  static Future<void> cetakStruk({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required List<Map<String, dynamic>> detail,
    required double total,
    required String metode,
    required double nominalBayar,
    String namaPelanggan = 'Pelanggan Umum',
  }) async {
    // Ukuran kertas thermal 80 mm.
    const double lebarKertasMm = 80;

    // Menghitung seluruh jumlah produk.
    final totalItem = detail.fold<int>(
      0,
      (jumlah, item) =>
          jumlah + (item['kuantitas'] as num).toInt(),
    );

    // Menghitung tinggi struk berdasarkan jumlah produk.
    final double tinggiKertas =
        300.0 + (detail.length * 48.0);

    final formatKertas = PdfPageFormat(
      lebarKertasMm * PdfPageFormat.mm,
      tinggiKertas,
      marginAll: 10,
    );

    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: formatKertas,
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // HEADER TOKO
              _garis(),

              pw.Center(
                child: pw.Text(
                  'BOLON COFFEE',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.Center(
                child: pw.Text(
                  'Jl. Kayutangi 2, Banjarmasin Utara',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),

              pw.Center(
                child: pw.Text(
                  'WA: 085347346699',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),

              _garis(),

              pw.SizedBox(height: 6),

              // INFORMASI TRANSAKSI
              _baris('No Faktur:', nomorFaktur),
              _baris('Tanggal:', _tanggal(tanggal)),
              _baris('Kasir:', namaKasir),
              _baris('Pelanggan:', namaPelanggan),
              _baris('Metode:', metode.toUpperCase()),

              pw.SizedBox(height: 6),
              _pemisah(),
              pw.SizedBox(height: 6),

              // DETAIL PESANAN
              ...detail.map((item) {
                final nama = item['nama_produk'].toString();

                final jumlah =
                    (item['kuantitas'] as num).toInt();

                final harga = item['harga'] as num;
                final subtotal = item['subtotal'] as num;

                return pw.Padding(
                  padding: const pw.EdgeInsets.only(
                    bottom: 8,
                  ),
                  child: pw.Column(
                    crossAxisAlignment:
                        pw.CrossAxisAlignment.stretch,
                    children: [
                      pw.Text(
                        nama,
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),

                      _baris(
                        '$jumlah x ${_rupiah(harga)}',
                        _rupiah(subtotal),
                      ),
                    ],
                  ),
                );
              }),

              _pemisah(),
              pw.SizedBox(height: 6),

              // TOTAL ITEM
              _baris(
                'Total Item:',
                '$totalItem Pcs',
              ),

              pw.SizedBox(height: 6),

              // TOTAL TAGIHAN
              _baris(
                'TOTAL TAGIHAN:',
                _rupiah(total),
                fontSize: 11,
                bold: true,
              ),

              pw.SizedBox(height: 6),

              // PEMBAYARAN
              _baris(
                'TUNAI/BAYAR:',
                _rupiah(nominalBayar),
                bold: true,
              ),

              _baris(
                'KEMBALIAN:',
                _rupiah(
                  (nominalBayar - total) < 0
                      ? 0
                      : nominalBayar - total,
                ),
                bold: true,
              ),

              pw.SizedBox(height: 8),
              _garis(),
              pw.SizedBox(height: 8),

              // FOOTER STRUK
              pw.Center(
                child: pw.Text(
                  'Terima Kasih Atas Kunjungan Anda',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 5),

              pw.Center(
                child: pw.Text(
                  '*** LUNAS & SAH ***',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),

              pw.SizedBox(height: 5),
              _garis(),
            ],
          );
        },
      ),
    );

    // Menyimpan PDF.
    final hasilPdf = await pdf.save();

    // Membuka tampilan cetak atau simpan PDF.
    await Printing.layoutPdf(
      name: 'Struk_$nomorFaktur.pdf',
      format: formatKertas,
      onLayout: (format) async => hasilPdf,
    );
  }
}
