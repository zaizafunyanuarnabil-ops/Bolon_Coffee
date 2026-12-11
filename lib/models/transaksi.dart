
class Transaksi {
  final int? id;
  final String nomorFaktur;
  final String tanggalTransaksi;
  final int? idKaryawan;
  final double subtotal;
  final double diskon;
  final double total;
  final String metodePembayaran;
  final double nominalBayar;
  final double kembalian;
  final String status;
  final String? catatan;
  final String? namaKaryawan;

  Transaksi({
    this.id,
    required this.nomorFaktur,
    required this.tanggalTransaksi,
    this.idKaryawan,
    required this.subtotal,
    this.diskon = 0,
    required this.total,
    required this.metodePembayaran,
    required this.nominalBayar,
    this.kembalian = 0,
    this.status = 'Selesai',
    this.catatan,
    this.namaKaryawan,
  });

  // Mengubah objek transaksi menjadi Map.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nomor_faktur': nomorFaktur,
      'tanggal_transaksi': tanggalTransaksi,
      'id_karyawan': idKaryawan,
      'subtotal': subtotal,
      'diskon': diskon,
      'total': total,
      'metode_pembayaran': metodePembayaran,
      'nominal_bayar': nominalBayar,
      'kembalian': kembalian,
      'status': status,
      'catatan': catatan,
    };
  }

  // Mengubah data SQLite menjadi objek transaksi.
  factory Transaksi.fromMap(Map<String, dynamic> map) {
    return Transaksi(
      id: map['id'] as int?,
      nomorFaktur: map['nomor_faktur'] as String,
      tanggalTransaksi: map['tanggal_transaksi'] as String,
      idKaryawan: map['id_karyawan'] as int?,
      subtotal: (map['subtotal'] as num).toDouble(),
      diskon: (map['diskon'] as num).toDouble(),
      total: (map['total'] as num).toDouble(),
      metodePembayaran: map['metode_pembayaran'] as String,
      nominalBayar: (map['nominal_bayar'] as num).toDouble(),
      kembalian: (map['kembalian'] as num).toDouble(),
      status: map['status'] as String,
      catatan: map['catatan'] as String?,
      namaKaryawan: map['nama_karyawan'] as String?,
    );
  }
}
