
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class StrukHelper {
  static String rupiah(num angka) {
    final nilai = angka.toInt().toString();
    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $hasil';
  }

  static String tanggal(DateTime tanggal) {
    return '${tanggal.day.toString().padLeft(2, '0')}/'
        '${tanggal.month.toString().padLeft(2, '0')}/'
        '${tanggal.year} '
        '${tanggal.hour.toString().padLeft(2, '0')}:'
        '${tanggal.minute.toString().padLeft(2, '0')}';
  }

  static String buatTeksStruk({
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
  }) {
    final buffer = StringBuffer();

    final totalItem = detail.fold<int>(
      0,
      (jumlah, item) =>
          jumlah + (item['kuantitas'] as num).toInt(),
    );

    buffer.writeln('================================');
    buffer.writeln('          BOLON COFFEE');
    buffer.writeln('Jl. Kayutangi 2, Banjarmasin Utara');
    buffer.writeln('        WA: 085347346699');
    buffer.writeln('================================');
    buffer.writeln();
    buffer.writeln('No Faktur : $nomorFaktur');
    buffer.writeln('Tanggal   : ${tanggal.toString().substring(0, 16)}');
    buffer.writeln('Kasir     : $namaKasir');
    buffer.writeln('Pelanggan : $namaPelanggan');
    buffer.writeln('--------------------------------');
    buffer.writeln('PESANAN');
    buffer.writeln('--------------------------------');

    for (final item in detail) {
      final nama = item['nama_produk'].toString();
      final jumlah = (item['kuantitas'] as num).toInt();
      final harga = item['harga'] as num;
      final subtotalItem = item['subtotal'] as num;
      final diskonItem = (item['diskon_persen'] as num?)?.toDouble() ?? 0;

      buffer.writeln(nama);
      if (diskonItem > 0) {
        buffer.writeln('Diskon ${diskonItem.toStringAsFixed(0)}%');
      }
      buffer.writeln(
        '$jumlah x ${rupiah(harga)} = ${rupiah(subtotalItem)}',
      );
      buffer.writeln();
    }

    buffer.writeln('--------------------------------');
    buffer.writeln('Total Item : $totalItem Pcs');
    buffer.writeln('Subtotal   : ${rupiah(subtotal)}');

    if (diskon > 0) {
      buffer.writeln('Diskon     : - ${rupiah(diskon)}');
    }

    buffer.writeln('--------------------------------');
    buffer.writeln('TOTAL      : ${rupiah(total)}');
    buffer.writeln('Metode     : ${metode.toUpperCase()}');
    buffer.writeln('Uang Bayar : ${rupiah(nominalBayar)}');
    buffer.writeln('Kembalian  : ${rupiah(nominalBayar - total)}');
    buffer.writeln('================================');
    buffer.writeln();
    buffer.writeln('       TERIMA KASIH SUDAH');
    buffer.writeln('          BERKUNJUNG!');
    buffer.writeln();
    buffer.writeln('          BOLON COFFEE');
    buffer.writeln('================================');

    return buffer.toString();
  }

  static Future<List<BluetoothInfo>> daftarPrinter() async {
    return await PrintBluetoothThermal.pairedBluetooths;
  }

  static Future<bool> hubungkanPrinter(String alamat) async {
    return await PrintBluetoothThermal.connect(
      macPrinterAddress: alamat,
    );
  }

  static Future<bool> cetakStruk({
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
    final terhubung = await PrintBluetoothThermal.connectionStatus;

    if (!terhubung) {
      throw Exception('Printer belum terhubung.');
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);

    List<int> bytes = [];

    bytes += generator.reset();

    bytes += generator.text(
      'BOLON COFFEE',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    bytes += generator.text(
      'Jl. Kayutangi 2, Banjarmasin Utara',
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text(
      'WA: 085347346699',
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.text('--------------------------------');
    bytes += generator.text('No: $nomorFaktur');
    bytes += generator.text('Tanggal: ${StrukHelper.tanggal(tanggal)}');
    bytes += generator.text('Kasir: $namaKasir');
    bytes += generator.text('Pelanggan: $namaPelanggan');
    bytes += generator.text('--------------------------------');

    bytes += generator.text(
      'PESANAN',
      styles: const PosStyles(bold: true),
    );

    for (final item in detail) {
      final nama = item['nama_produk'].toString();
      final jumlah = (item['kuantitas'] as num).toInt();
      final harga = item['harga'] as num;
      final subtotalItem = item['subtotal'] as num;
      final diskonItem =
          (item['diskon_persen'] as num?)?.toDouble() ?? 0;

      bytes += generator.text(nama);

      if (diskonItem > 0) {
        bytes += generator.text(
          'Diskon ${diskonItem.toStringAsFixed(0)}%',
        );
      }

      bytes += generator.row([
        PosColumn(
          text: '$jumlah x ${rupiah(harga)}',
          width: 7,
        ),
        PosColumn(
          text: rupiah(subtotalItem),
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.text('--------------------------------');

    bytes += generator.row([
      PosColumn(text: 'Subtotal', width: 6),
      PosColumn(
        text: rupiah(subtotal),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    if (diskon > 0) {
      bytes += generator.row([
        PosColumn(text: 'Diskon', width: 6),
        PosColumn(
          text: '-${rupiah(diskon)}',
          width: 6,
          styles: const PosStyles(
            align: PosAlign.right,
            bold: true,
          ),
        ),
      ]);
    }

    bytes += generator.text('--------------------------------');

    bytes += generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: rupiah(total),
        width: 6,
        styles: const PosStyles(
          align: PosAlign.right,
          bold: true,
        ),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Metode', width: 6),
      PosColumn(
        text: metode.toUpperCase(),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Uang Bayar', width: 6),
      PosColumn(
        text: rupiah(nominalBayar),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Kembalian', width: 6),
      PosColumn(
        text: rupiah(nominalBayar - total),
        width: 6,
        styles: const PosStyles(
          align: PosAlign.right,
          bold: true,
        ),
      ),
    ]);

    bytes += generator.text('--------------------------------');

    bytes += generator.text(
      'TERIMA KASIH SUDAH BERKUNJUNG!',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
      ),
    );

    bytes += generator.text(
      'BOLON COFFEE',
      styles: const PosStyles(align: PosAlign.center),
    );

    bytes += generator.feed(3);
    bytes += generator.cut();

    final berhasil = await PrintBluetoothThermal.writeBytes(bytes);

    if (!berhasil) {
      throw Exception('Gagal mengirim struk ke printer.');
    }

    return true;
  }
}
