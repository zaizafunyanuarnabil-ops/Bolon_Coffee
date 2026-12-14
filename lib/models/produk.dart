
class Produk {
  final int? id;
  final String kodeProduk;
  final String namaProduk;
  final String kategori;
  final String? deskripsi;
  final double hargaModal;

  // Harga jual normal sebelum diskon.
  final double hargaJual;

  // Persentase diskon, maksimal 50%.
  final double diskon;

  final int stok;
  final int stokMinimum;
  final String? gambarUrl;
  final int aktif;
  final String? createdAt;
  final String? updatedAt;

  Produk({
    this.id,
    required this.kodeProduk,
    required this.namaProduk,
    required this.kategori,
    this.deskripsi,
    this.hargaModal = 0,
    required this.hargaJual,
    this.diskon = 0,
    this.stok = 0,
    this.stokMinimum = 0,
    this.gambarUrl,
    this.aktif = 1,
    this.createdAt,
    this.updatedAt,
  });

  // Menghitung nominal potongan harga.
  double get potonganHarga {
    final diskonValid = diskon.clamp(0, 50);
    return (hargaJual * diskonValid / 100).roundToDouble();
  }

  // Menghitung harga setelah diskon.
  // Jika diskon 0%, harga tetap normal.
  double get hargaSetelahDiskon {
    return hargaJual - potonganHarga;
  }

  // Mengubah data produk menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode_produk': kodeProduk,
      'nama_produk': namaProduk,
      'kategori': kategori,
      'deskripsi': deskripsi,
      'harga_modal': hargaModal,
      'harga_jual': hargaJual,
      'diskon': diskon,
      'stok': stok,
      'stok_minimum': stokMinimum,
      'gambar_url': gambarUrl,
      'aktif': aktif,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // Mengubah data dari SQLite menjadi objek Produk.
  factory Produk.fromMap(Map<String, dynamic> map) {
    return Produk(
      id: map['id'] as int?,
      kodeProduk: map['kode_produk'] as String,
      namaProduk: map['nama_produk'] as String,
      kategori: map['kategori'] as String,
      deskripsi: map['deskripsi'] as String?,
      hargaModal: (map['harga_modal'] as num).toDouble(),
      hargaJual: (map['harga_jual'] as num).toDouble(),
      diskon: (map['diskon'] as num?)?.toDouble() ?? 0,
      stok: map['stok'] as int,
      stokMinimum: map['stok_minimum'] as int,
      gambarUrl: map['gambar_url'] as String?,
      aktif: map['aktif'] as int,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }
}
