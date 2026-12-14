
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class PengaturanPrinterPage extends StatefulWidget {
  const PengaturanPrinterPage({super.key});

  @override
  State<PengaturanPrinterPage> createState() =>
      _PengaturanPrinterPageState();
}

class _PengaturanPrinterPageState
    extends State<PengaturanPrinterPage> {
  List<BluetoothInfo> daftarPrinter = [];

  bool bluetoothAktif = false;
  bool terhubung = false;
  bool loading = false;

  String? printerTerpilih;
  String? macPrinterTerpilih;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      cekBluetooth();
    }
  }

  Future<void> cekBluetooth() async {
    if (kIsWeb) return;

    setState(() => loading = true);

    try {
      final izin =
          await PrintBluetoothThermal.isPermissionBluetoothGranted;

      if (!izin) {
        tampilkanPesan(
          'Izin Bluetooth belum diberikan. '
          'Periksa izin aplikasi BOLON COFFEE di pengaturan HP.',
        );
        return;
      }

      final aktif = await PrintBluetoothThermal.bluetoothEnabled;
      final koneksi =
          await PrintBluetoothThermal.connectionStatus;

      if (!mounted) return;

      setState(() {
        bluetoothAktif = aktif;
        terhubung = koneksi;
      });

      if (aktif) {
        await ambilDaftarPrinter();
      } else {
        setState(() => daftarPrinter = []);
      }
    } catch (e) {
      tampilkanPesan('Gagal memeriksa Bluetooth: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> ambilDaftarPrinter() async {
    try {
      final hasil = await PrintBluetoothThermal.pairedBluetooths;

      if (!mounted) return;

      setState(() {
        daftarPrinter = hasil;
      });
    } catch (e) {
      tampilkanPesan('Gagal mengambil daftar printer: $e');
    }
  }

  Future<void> hubungkanPrinter(BluetoothInfo printer) async {
    setState(() => loading = true);

    try {
      final hasil = await PrintBluetoothThermal.connect(
        macPrinterAddress: printer.macAdress,
      );

      if (!mounted) return;

      if (hasil) {
        setState(() {
          terhubung = true;
          printerTerpilih = printer.name;
          macPrinterTerpilih = printer.macAdress;
        });

        tampilkanPesan(
          'Berhasil terhubung ke ${printer.name}',
        );
      } else {
        tampilkanPesan(
          'Gagal menghubungkan printer. Coba lagi.',
        );
      }
    } catch (e) {
      tampilkanPesan('Koneksi gagal: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> putuskanPrinter() async {
    setState(() => loading = true);

    try {
      await PrintBluetoothThermal.disconnect;

      if (!mounted) return;

      setState(() {
        terhubung = false;
        printerTerpilih = null;
        macPrinterTerpilih = null;
      });

      tampilkanPesan('Koneksi printer diputus.');
    } catch (e) {
      tampilkanPesan('Gagal memutus koneksi: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void tampilkanPesan(String pesan) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const cokelat = Color(0xFF795548);
    const krem = Color(0xFFFAF7F2);

    if (kIsWeb) {
      return Scaffold(
        backgroundColor: krem,
        appBar: AppBar(
          title: const Text('Pengaturan Printer'),
          backgroundColor: krem,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Pengaturan printer Bluetooth perlu '
              'dijalankan melalui aplikasi BOLON COFFEE '
              'di HP Android.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: krem,
      appBar: AppBar(
        title: const Text(
          'Pengaturan Printer',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF4E342E),
          ),
        ),
        backgroundColor: krem,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: loading ? null : cekBluetooth,
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui',
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: cokelat,
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.print_rounded,
                          size: 55,
                          color: cokelat,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Printer Thermal BOLON COFFEE',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4E342E),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              bluetoothAktif
                                  ? Icons.bluetooth_connected
                                  : Icons.bluetooth_disabled,
                              color: bluetoothAktif
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              bluetoothAktif
                                  ? 'Bluetooth Aktif'
                                  : 'Bluetooth Tidak Aktif',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 10,
                              color: terhubung
                                  ? Colors.green
                                  : Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              terhubung
                                  ? 'Printer Terhubung'
                                  : 'Printer Belum Terhubung',
                              style: TextStyle(
                                color: terhubung
                                    ? Colors.green
                                    : Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (terhubung &&
                            printerTerpilih != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            printerTerpilih!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: cokelat,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Daftar Printer',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4E342E),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'Pilih printer Bluetooth yang sudah '
                    'dipasangkan melalui pengaturan HP.',
                    style: TextStyle(
                      color: Colors.grey[700],
                    ),
                  ),

                  const SizedBox(height: 15),

                  if (daftarPrinter.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.bluetooth_searching,
                            size: 45,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada printer ditemukan',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pasangkan printer melalui pengaturan '
                            'Bluetooth HP, lalu tekan tombol '
                            'Perbarui.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),

                  ...daftarPrinter.map((printer) {
                    final dipilih =
                        macPrinterTerpilih == printer.macAdress &&
                        terhubung;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: dipilih
                              ? cokelat
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: krem,
                          child: Icon(
                            Icons.print,
                            color: cokelat,
                          ),
                        ),
                        title: Text(
                          printer.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(printer.macAdress),
                        trailing: dipilih
                            ? const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              )
                            : ElevatedButton(
                                onPressed: loading
                                    ? null
                                    : () => hubungkanPrinter(
                                          printer,
                                        ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: cokelat,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Hubungkan'),
                              ),
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  if (terhubung)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: loading
                            ? null
                            : putuskanPrinter,
                        icon: const Icon(Icons.link_off),
                        label: const Text('Putuskan Koneksi'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.all(15),
                        ),
                      ),
                    ),

                  const SizedBox(height: 15),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: loading ? null : cekBluetooth,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Perbarui Daftar Printer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cokelat,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
