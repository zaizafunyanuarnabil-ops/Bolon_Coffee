
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database/database_helper.dart';

class KelolaMemberPage extends StatefulWidget {
  const KelolaMemberPage({super.key});

  @override
  State<KelolaMemberPage> createState() => _KelolaMemberPageState();
}

class _KelolaMemberPageState extends State<KelolaMemberPage> {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);

  final DatabaseHelper db = DatabaseHelper.instance;

  List<Map<String, dynamic>> daftarMember = [];
  bool sedangMemuat = true;

  @override
  void initState() {
    super.initState();

    muatMember();

    DatabaseHelper.perubahanData.addListener(
      _onPerubahanData,
    );
  }

  // =========================
  // SINKRONISASI OTOMATIS
  // =========================

  void _onPerubahanData() {
    if (!mounted) return;

    muatMember();
  }

  @override
  void dispose() {
    DatabaseHelper.perubahanData.removeListener(
      _onPerubahanData,
    );

    super.dispose();
  }

  // =========================
  // MEMUAT DATA MEMBER
  // =========================

  Future<void> muatMember() async {
    try {
      final data = await db.getMember();

      if (!mounted) return;

      setState(() {
        daftarMember = data;
        sedangMemuat = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMemuat = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat member: $e'),
        ),
      );
    }
  }

  // =========================
  // MENGAMBIL LOKASI GPS
  // =========================

  Future<Position?> ambilLokasi() async {
    try {
      bool layananAktif =
          await Geolocator.isLocationServiceEnabled();

      if (!layananAktif) {
        throw Exception(
          'Layanan lokasi belum aktif. Aktifkan GPS terlebih dahulu.',
        );
      }

      LocationPermission izin =
          await Geolocator.checkPermission();

      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }

      if (izin == LocationPermission.denied) {
        throw Exception('Izin akses lokasi ditolak.');
      }

      if (izin == LocationPermission.deniedForever) {
        throw Exception(
          'Izin lokasi ditolak permanen. Aktifkan melalui pengaturan perangkat.',
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      if (!mounted) return null;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil lokasi: $e'),
        ),
      );

      return null;
    }
  }

  // =========================
  // MEMBUKA GOOGLE MAPS
  // =========================

  Future<void> bukaGoogleMaps(
    double latitude,
    double longitude,
  ) async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );

    try {
      final berhasil = await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );

      if (!berhasil && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka Google Maps.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuka Google Maps: $e'),
        ),
      );
    }
  }

  // =========================
  // FORM TAMBAH DAN EDIT
  // =========================

  Future<void> tampilkanForm({
    Map<String, dynamic>? member,
  }) async {
    final namaController = TextEditingController(
      text: member?['nama_pelanggan']?.toString() ?? '',
    );

    final waController = TextEditingController(
      text: member?['nomor_wa']?.toString() ?? '',
    );

    final alamatController = TextEditingController(
      text: member?['alamat']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    double? latitude =
        (member?['latitude'] as num?)?.toDouble();

    double? longitude =
        (member?['longitude'] as num?)?.toDouble();

    final bool? simpan = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, ubahDialog) {
            return AlertDialog(
              backgroundColor: cream,

              title: Text(
                member == null
                    ? 'Tambah Member'
                    : 'Edit Member',
                style: const TextStyle(
                  color: darkBrown,
                  fontWeight: FontWeight.bold,
                ),
              ),

              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: namaController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Member',
                            prefixIcon: Icon(
                              Icons.person_outline,
                            ),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null ||
                                value.trim().isEmpty) {
                              return 'Nama member wajib diisi';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        TextFormField(
                          controller: waController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Nomor WhatsApp',
                            prefixIcon: Icon(
                              Icons.phone_android,
                            ),
                            hintText: 'Contoh: 081234567890',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final nomor =
                                value?.trim() ?? '';

                            if (nomor.isEmpty) {
                              return 'Nomor WhatsApp wajib diisi';
                            }

                            if (!RegExp(r'^[0-9+]+$')
                                .hasMatch(nomor)) {
                              return 'Nomor WhatsApp tidak valid';
                            }

                            if (nomor.length < 10) {
                              return 'Nomor WhatsApp terlalu pendek';
                            }

                            return null;
                          },
                        ),

                        const SizedBox(height: 15),

                        TextFormField(
                          controller: alamatController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Alamat Member',
                            prefixIcon: Icon(
                              Icons.location_on_outlined,
                            ),
                            hintText: 'Masukkan alamat member',
                            border: OutlineInputBorder(),
                          ),
                        ),

                        const SizedBox(height: 15),

                        // TOMBOL AMBIL LOKASI

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brown,
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),

                            icon: const Icon(
                              Icons.my_location,
                            ),

                            label: const Text(
                              'Ambil Lokasi Saya',
                            ),

                            onPressed: () async {
                              final posisi =
                                  await ambilLokasi();

                              if (posisi != null) {
                                ubahDialog(() {
                                  latitude = posisi.latitude;
                                  longitude = posisi.longitude;
                                });
                              }
                            },
                          ),
                        ),

                        const SizedBox(height: 10),

                        // KOORDINAT LOKASI

                        if (latitude != null &&
                            longitude != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE5DC),
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Lokasi berhasil diperoleh',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 6),

                                Text(
                                  'Latitude: ${latitude!.toStringAsFixed(6)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: darkBrown,
                                  ),
                                ),

                                Text(
                                  'Longitude: ${longitude!.toStringAsFixed(6)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: darkBrown,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 8),

                          // BUKA GOOGLE MAPS

                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: brown,
                              ),

                              icon: const Icon(
                                Icons.map_outlined,
                              ),

                              label: const Text(
                                'Buka Google Maps',
                              ),

                              onPressed: () {
                                bukaGoogleMaps(
                                  latitude!,
                                  longitude!,
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Batal'),
                ),

                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: brown,
                    foregroundColor: Colors.white,
                  ),

                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext, true);
                    }
                  },

                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    // =========================
    // SIMPAN DATA MEMBER
    // =========================

    if (simpan == true) {
      try {
        final dataMember = <String, dynamic>{
          'nama_pelanggan': namaController.text.trim(),
          'nomor_wa': waController.text.trim(),
          'alamat': alamatController.text.trim(),
          'latitude': latitude,
          'longitude': longitude,
          'status_member': 1,
        };

        if (member == null) {
          final kode =
              'BC${DateTime.now().millisecondsSinceEpoch}';

          dataMember['kode_member'] = kode;

          await db.insertPelanggan(dataMember);
        } else {
          dataMember['kode_member'] =
              member['kode_member'];

          await db.updatePelanggan(
            member['id'] as int,
            dataMember,
          );
        }

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              member == null
                  ? 'Member berhasil ditambahkan'
                  : 'Data member berhasil diperbarui',
            ),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan member: $e',
            ),
          ),
        );
      }
    }

    namaController.dispose();
    waController.dispose();
    alamatController.dispose();
  }

  // =========================
  // HAPUS MEMBER
  // =========================

  Future<void> hapusMember(
    Map<String, dynamic> member,
  ) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Member?'),

          content: Text(
            'Apakah kamu yakin ingin menghapus '
            '${member['nama_pelanggan']}?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),

              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi == true) {
      try {
        await db.deletePelanggan(
          member['id'] as int,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Member berhasil dihapus'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menghapus member: $e',
            ),
          ),
        );
      }
    }
  }

  // =========================
  // TAMPILAN HALAMAN
  // =========================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,

      appBar: AppBar(
        backgroundColor: cream,
        foregroundColor: darkBrown,
        elevation: 0,

        title: const Text(
          'Kelola Member',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => tampilkanForm(),
        backgroundColor: brown,
        foregroundColor: Colors.white,
        icon: const Icon(
          Icons.person_add_alt_1,
        ),
        label: const Text('Tambah Member'),
      ),

      body: RefreshIndicator(
        onRefresh: muatMember,

        child: sedangMemuat
            ? const Center(
                child: CircularProgressIndicator(
                  color: brown,
                ),
              )

            : daftarMember.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),

                      Icon(
                        Icons.people_outline,
                        size: 75,
                        color: Colors.brown,
                      ),

                      SizedBox(height: 15),

                      Center(
                        child: Text(
                          'Belum ada member BOLON COFFEE',
                          style: TextStyle(
                            color: darkBrown,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                      SizedBox(height: 8),

                      Center(
                        child: Text(
                          'Tekan tombol Tambah Member untuk memulai.',
                          style: TextStyle(
                            color: Colors.brown,
                          ),
                        ),
                      ),
                    ],
                  )

                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      90,
                    ),

                    itemCount: daftarMember.length,

                    itemBuilder: (context, index) {
                      final member = daftarMember[index];

                      final lat =
                          (member['latitude'] as num?)
                              ?.toDouble();

                      final lng =
                          (member['longitude'] as num?)
                              ?.toDouble();

                      return Card(
                        color: Colors.white,
                        elevation: 2,

                        margin: const EdgeInsets.only(
                          bottom: 12,
                        ),

                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(16),
                        ),

                        child: Padding(
                          padding: const EdgeInsets.all(15),

                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 25,
                                backgroundColor:
                                    Color(0xFFD7B899),

                                child: Icon(
                                  Icons.person,
                                  color: darkBrown,
                                  size: 28,
                                ),
                              ),

                              const SizedBox(width: 13),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      member['nama_pelanggan']
                                              ?.toString() ??
                                          '',
                                      style: const TextStyle(
                                        fontWeight:
                                            FontWeight.bold,
                                        fontSize: 15,
                                        color: darkBrown,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    Text(
                                      'ID: ${member['kode_member'] ?? '-'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.brown,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    Text(
                                      member['nomor_wa']
                                              ?.toString() ??
                                          '',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                      ),
                                    ),

                                    if ((member['alamat'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 4),

                                      Text(
                                        member['alamat'].toString(),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.brown,
                                        ),
                                      ),
                                    ],

                                    const SizedBox(height: 7),

                                    const Text(
                                      'MEMBER AKTIF',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.green,
                                        fontWeight:
                                            FontWeight.bold,
                                      ),
                                    ),

                                    if (lat != null &&
                                        lng != null)
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.zero,
                                          foregroundColor: brown,
                                        ),

                                        onPressed: () {
                                          bukaGoogleMaps(
                                            lat,
                                            lng,
                                          );
                                        },

                                        icon: const Icon(
                                          Icons.location_on,
                                          size: 16,
                                        ),

                                        label: const Text(
                                          'Lihat Lokasi',
                                          style: TextStyle(
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    tampilkanForm(
                                      member: member,
                                    );
                                  } else if (value == 'hapus') {
                                    hapusMember(member);
                                  }
                                },

                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',

                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.edit,
                                          size: 18,
                                        ),

                                        SizedBox(width: 8),

                                        Text('Edit'),
                                      ],
                                    ),
                                  ),

                                  PopupMenuItem(
                                    value: 'hapus',

                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                          size: 18,
                                        ),

                                        SizedBox(width: 8),

                                        Text('Hapus'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
