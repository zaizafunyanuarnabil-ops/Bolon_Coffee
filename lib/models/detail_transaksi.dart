
class DetailTransaksi {
  final int? id;
  final int idTransaksi;
  final int? idProduk;
  final String namaProduk;
  final double harga;
  final int kuantitas;
  final double subtotal;

  DetailTransaksi({
    this.id,
    required this.idTransaksi,
    this.idProduk,
    required this.namaProduk,
    required this.harga,
    required this.kuantitas,
    required this.subtotal,
  });

  // Mengubah objek menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'id_transaksi': idTransaksi,
      'id_produk': idProduk,
      'nama_produk': namaProduk,
      'harga': harga,
      'kuantitas': kuantitas,
      'subtotal': subtotal,
    };
  }

  // Mengubah data SQLite menjadi objek DetailTransaksi.
  factory DetailTransaksi.fromMap(Map<String, dynamic> map) {
    return DetailTransaksi(
      id: map['id'] as int?,
      idTransaksi: map['id_transaksi'] as int,
      idProduk: map['id_produk'] as int?,
      namaProduk: map['nama_produk'] as String,
      harga: (map['harga'] as num).toDouble(),
      kuantitas: map['kuantitas'] as int,
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }
}
