
class Karyawan {
  final int? id;
  final String kodeKaryawan;
  final String namaKaryawan;
  final String pinHash;
  final String peran;
  final String? nomorWa;
  final int aktif;
  final String? createdAt;

  Karyawan({
    this.id,
    required this.kodeKaryawan,
    required this.namaKaryawan,
    required this.pinHash,
    required this.peran,
    this.nomorWa,
    this.aktif = 1,
    this.createdAt,
  });

  // Mengubah objek Karyawan menjadi Map untuk SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kode_karyawan': kodeKaryawan,
      'nama_karyawan': namaKaryawan,
      'pin_hash': pinHash,
      'peran': peran,
      'nomor_wa': nomorWa,
      'aktif': aktif,
      'created_at': createdAt,
    };
  }

  // Mengubah data SQLite menjadi objek Karyawan.
  factory Karyawan.fromMap(Map<String, dynamic> map) {
    return Karyawan(
      id: map['id'] as int?,
      kodeKaryawan: map['kode_karyawan'] as String,
      namaKaryawan: map['nama_karyawan'] as String,
      pinHash: map['pin_hash'] as String,
      peran: map['peran'] as String,
      nomorWa: map['nomor_wa'] as String?,
      aktif: map['aktif'] as int,
      createdAt: map['created_at'] as String?,
    );
  }
}
