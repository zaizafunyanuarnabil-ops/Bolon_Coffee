
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class ProfilTokoPage extends StatefulWidget {
  const ProfilTokoPage({super.key});

  @override
  State<ProfilTokoPage> createState() => _ProfilTokoPageState();
}

class _ProfilTokoPageState extends State<ProfilTokoPage> {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);

  final _formKey = GlobalKey<FormState>();

  final _namaController = TextEditingController();
  final _alamatController = TextEditingController();
  final _nomorWaController = TextEditingController();
  final _footerController = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    DatabaseHelper.perubahanData.addListener(_onPerubahanData);

    _muatProfil();
  }

  void _onPerubahanData() {
    if (!mounted || _saving) return;

    _muatProfil();
  }

  @override
  void dispose() {
    DatabaseHelper.perubahanData.removeListener(_onPerubahanData);

    _namaController.dispose();
    _alamatController.dispose();
    _nomorWaController.dispose();
    _footerController.dispose();

    super.dispose();
  }

  Future<void> _muatProfil() async {
    try {
      final profil = await DatabaseHelper.instance.getProfilToko();

      if (!mounted) return;

      if (profil != null) {
        _namaController.text =
            profil['nama_toko']?.toString() ?? 'BOLON COFFEE';

        _alamatController.text =
            profil['alamat']?.toString() ?? '';

        _nomorWaController.text =
            profil['nomor_wa']?.toString() ?? '';

        _footerController.text =
            profil['footer_struk']?.toString() ??
                'Terima kasih telah berkunjung!';
      }
    } catch (e) {
      if (!mounted) return;

      _pesan('Gagal memuat profil toko: $e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _simpanProfil() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
    });

    try {
      await DatabaseHelper.instance.updateProfilToko({
        'nama_toko': _namaController.text.trim(),
        'alamat': _alamatController.text.trim(),
        'nomor_wa': _nomorWaController.text.trim(),
        'footer_struk': _footerController.text.trim(),
      });

      if (!mounted) return;

      _pesan('Profil toko berhasil disimpan!');
    } catch (e) {
      if (!mounted) return;

      _pesan('Gagal menyimpan profil toko: $e', error: true);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  void _pesan(String pesan, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: error ? Colors.red.shade700 : darkBrown,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? helperText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: darkBrown,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: (value) {
            if (label == 'Nama Toko' &&
                (value == null || value.trim().isEmpty)) {
              return 'Nama toko wajib diisi';
            }

            return null;
          },
          decoration: InputDecoration(
            hintText: hint,
            helperText: helperText,
            prefixIcon: Icon(icon, color: brown),
            filled: true,
            fillColor: cream,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: Color(0xFFE8DED5),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: brown,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: cream,
        elevation: 0,
        title: const Text(
          'Profil Toko',
          style: TextStyle(
            color: darkBrown,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: brown),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: darkBrown,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.coffee_rounded,
                            color: Color(0xFFD7B899),
                            size: 42,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'BOLON COFFEE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Informasi dan identitas toko',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Text(
                      'Informasi Toko',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: darkBrown,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _field(
                      label: 'Nama Toko',
                      hint: 'Masukkan nama toko',
                      icon: Icons.store_outlined,
                      controller: _namaController,
                    ),
                    const SizedBox(height: 18),
                    _field(
                      label: 'Alamat Toko',
                      hint: 'Masukkan alamat lengkap toko',
                      icon: Icons.location_on_outlined,
                      controller: _alamatController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 18),
                    _field(
                      label: 'Nomor WhatsApp',
                      hint: 'Contoh: 628123456789',
                      icon: Icons.phone_outlined,
                      controller: _nomorWaController,
                      keyboardType: TextInputType.phone,
                      helperText:
                          'Gunakan kode negara 62 jika diperlukan.',
                    ),
                    const SizedBox(height: 25),
                    const Text(
                      'Pengaturan Struk',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: darkBrown,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _field(
                      label: 'Footer Struk',
                      hint: 'Terima kasih telah berkunjung!',
                      icon: Icons.receipt_long_outlined,
                      controller: _footerController,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _simpanProfil,
                        icon: _saving
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _saving
                              ? 'Menyimpan...'
                              : 'Simpan Perubahan',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brown,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }
}
