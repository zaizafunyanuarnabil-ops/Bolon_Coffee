

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class StrukHelper {
  static String _rupiah(num angka) {
    final nilai = angka.toInt().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $hasil';
  }

  static String _tanggal(DateTime tanggal) {
    String duaDigit(int angka) => angka.toString().padLeft(2, '0');

    return '${duaDigit(tanggal.day)}/'
        '${duaDigit(tanggal.month)}/'
        '${tanggal.year} '
        '${duaDigit(tanggal.hour)}:'
        '${duaDigit(tanggal.minute)}';
  }

  static Future<void> cetakStruk({
    required String nomorFaktur,
    required DateTime tanggal,
    required String namaKasir,
    required List<Map<String, dynamic>> detail,
    required double total,
    required String metode,
    required double nominalBayar,
  }) async {
    // Ukuran kertas thermal 80 mm.
    // Ubah menjadi 58 jika menggunakan printer thermal 58 mm.
    const double lebarKertasMm = 80;

    // Gunakan double agar sesuai dengan parameter PdfPageFormat.
    final double tinggiKertas = 340.0 + (detail.length * 55.0);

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
              pw.Center(
                child: pw.Text(
                  'BOLON COFFEE',
                  style: pw.TextStyle(
                    fontSize: 19,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Center(
                child: pw.Text(
                  'COFFEE - GOOD MOOD - GOOD DAY',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Text('STRUK PEMBAYARAN'),
              pw.SizedBox(height: 5),
              pw.Text('No: $nomorFaktur'),
              pw.Text('Tanggal: ${_tanggal(tanggal)}'),
              pw.Text('Kasir: $namaKasir'),
              pw.Divider(),

              pw.Text(
                'DETAIL PESANAN',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),

              ...detail.map((item) {
                final nama = item['nama_produk'].toString();
                final jumlah = (item['kuantitas'] as num).toInt();
                final harga = item['harga'] as num;
                final subtotal = item['subtotal'] as num;

                return pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 9),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        nama,
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Row(
                        mainAxisAlignment:
                            pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('$jumlah x ${_rupiah(harga)}'),
                          pw.Text(_rupiah(subtotal)),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              pw.Divider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    _rupiah(total),
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
              pw.Text('Metode pembayaran: $metode'),
              pw.Text('Uang diterima: ${_rupiah(nominalBayar)}'),
              pw.Text(
                'Kembalian: ${_rupiah(nominalBayar - total)}',
              ),
              pw.SizedBox(height: 15),
              pw.Divider(),
              pw.Center(
                child: pw.Text(
                  'TERIMA KASIH!',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Center(
                child: pw.Text(
                  'Selamat menikmati kopi Anda.',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          );
        },
      ),
    );

    final hasilPdf = await pdf.save();

    await Printing.layoutPdf(
      name: 'Struk_$nomorFaktur.pdf',
      format: formatKertas,
      onLayout: (format) async => hasilPdf,
    );
  }
}