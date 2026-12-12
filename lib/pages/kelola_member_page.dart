
import 'package:flutter/material.dart';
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
  }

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
        SnackBar(content: Text('Gagal memuat member: $e')),
      );
    }
  }

  Future<void> tampilkanForm({
    Map<String, dynamic>? member,
  }) async {
    final namaController = TextEditingController(
      text: member?['nama_pelanggan']?.toString() ?? '',
    );

    final waController = TextEditingController(
      text: member?['nomor_wa']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final bool? simpan = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cream,
          title: Text(
            member == null ? 'Tambah Member' : 'Edit Member',
            style: const TextStyle(
              color: darkBrown,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Member',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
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
                    prefixIcon: Icon(Icons.phone_android),
                    hintText: 'Contoh: 081234567890',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final nomor = value?.trim() ?? '';

                    if (nomor.isEmpty) {
                      return 'Nomor WhatsApp wajib diisi';
                    }

                    if (!RegExp(r'^[0-9+]+$').hasMatch(nomor)) {
                      return 'Nomor WhatsApp tidak valid';
                    }

                    if (nomor.length < 10) {
                      return 'Nomor WhatsApp terlalu pendek';
                    }

                    return null;
                  },
                ),
              ],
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

    if (simpan == true) {
      try {
        final nama = namaController.text.trim();
        final nomor = waController.text.trim();

        if (member == null) {
          final kode = 'BC${DateTime.now().millisecondsSinceEpoch}';

          await db.insertPelanggan({
            'nama_pelanggan': nama,
            'nomor_wa': nomor,
            'kode_member': kode,
            'status_member': 1,
          });
        } else {
          await db.updatePelanggan(
            member['id'] as int,
            {
              'nama_pelanggan': nama,
              'nomor_wa': nomor,
              'kode_member': member['kode_member'],
              'status_member': 1,
            },
          );
        }

        await muatMember();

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
          SnackBar(content: Text('Gagal menyimpan member: $e')),
        );
      }
    }

    namaController.dispose();
    waController.dispose();
  }

  Future<void> hapusMember(Map<String, dynamic> member) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Member?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus ${member['nama_pelanggan']}?',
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
        await db.deletePelanggan(member['id'] as int);
        await muatMember();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Member berhasil dihapus'),
          ),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menghapus member: $e')),
        );
      }
    }
  }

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
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Tambah Member'),
      ),
      body: RefreshIndicator(
        onRefresh: muatMember,
        child: sedangMemuat
            ? const Center(
                child: CircularProgressIndicator(color: brown),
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
                          style: TextStyle(color: Colors.brown),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    itemCount: daftarMember.length,
                    itemBuilder: (context, index) {
                      final member = daftarMember[index];

                      return Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 25,
                                backgroundColor: const Color(0xFFD7B899),
                                child: const Icon(
                                  Icons.person,
                                  color: darkBrown,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 13),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      member['nama_pelanggan']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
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
                                      member['nomor_wa']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 7),
                                    const Text(
                                      'MEMBER AKTIF',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    tampilkanForm(member: member);
                                  } else if (value == 'hapus') {
                                    hapusMember(member);
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, size: 18),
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
