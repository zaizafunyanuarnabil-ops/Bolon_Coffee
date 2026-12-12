
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'main_navigation_page.dart';

class SplashLoginPage extends StatefulWidget {
  final bool showSplash;

  const SplashLoginPage({
    super.key,
    this.showSplash = true,
  });

  @override
  State<SplashLoginPage> createState() => _SplashLoginPageState();
}

class _SplashLoginPageState extends State<SplashLoginPage>
    with SingleTickerProviderStateMixin {
  static const Color brown = Color(0xFF795548);
  static const Color darkBrown = Color(0xFF4E342E);
  static const Color cream = Color(0xFFFAF7F2);
  static const Color lightBrown = Color(0xFFD7B899);

  late final AnimationController _splashController;

  bool _splashSelesai = false;
  String? _peranTerpilih;

  final TextEditingController _pinController =
      TextEditingController();

  bool _sembunyikanPin = true;
  String? _pesanError;

  final Map<String, String> _daftarPin = {
    'Admin': '131211',
    'Kasir': '242322',
    'Manajer': '353433',
  };

  @override
  void initState() {
    super.initState();

    _splashSelesai = !widget.showSplash;

    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );

    if (widget.showSplash) {
      _splashController.addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _splashSelesai = true;
          });
        }
      });

      _splashController.forward();
    }
  }

  @override
  void dispose() {
    _splashController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _pilihPeran(String peran) {
    setState(() {
      _peranTerpilih = peran;
      _pinController.clear();
      _pesanError = null;
    });
  }

  void _login() {
    final peran = _peranTerpilih;
    final pin = _pinController.text;

    if (peran == null) return;

    if (pin.isEmpty) {
      setState(() {
        _pesanError = 'Masukkan PIN terlebih dahulu.';
      });
      return;
    }

    if (pin == _daftarPin[peran]) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MainNavigationPage(
            role: peran,
          ),
        ),
      );
    } else {
      setState(() {
        _pesanError = 'PIN yang kamu masukkan salah.';
        _pinController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashSelesai) {
      return _halamanSplash();
    }

    return _halamanLogin();
  }

  Widget _halamanSplash() {
    return Scaffold(
      backgroundColor: cream,
      body: Center(
        child: AnimatedBuilder(
          animation: _splashController,
          builder: (context, child) {
            final progress = _splashController.value;
            final sisaWaktu = (10 * (1 - progress)).ceil();

            return Padding(
              padding: const EdgeInsets.all(30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 115,
                    height: 115,
                    decoration: BoxDecoration(
                      color: brown,
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: const Icon(
                      Icons.coffee_rounded,
                      size: 65,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'BOLON COFFEE',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: darkBrown,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Fresh Coffee, Fresh Mood!',
                    style: TextStyle(
                      color: brown,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 45),
                  SizedBox(
                    width: 230,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor:
                          lightBrown.withValues(alpha: 0.4),
                      valueColor:
                          const AlwaysStoppedAnimation<Color>(brown),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'Menyiapkan aplikasi... $sisaWaktu detik',
                    style: const TextStyle(
                      color: darkBrown,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _halamanLogin() {
    return Scaffold(
      backgroundColor: cream,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.withValues(alpha: 0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.coffee_rounded,
                    color: brown,
                    size: 55,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'BOLON COFFEE',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: darkBrown,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Silakan pilih peran untuk melanjutkan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.brown,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _kartuPeran(
                    'Admin',
                    Icons.admin_panel_settings_rounded,
                  ),
                  const SizedBox(height: 10),
                  _kartuPeran(
                    'Kasir',
                    Icons.point_of_sale_rounded,
                  ),
                  const SizedBox(height: 10),
                  _kartuPeran(
                    'Manajer',
                    Icons.manage_accounts_rounded,
                  ),
                  if (_peranTerpilih != null) ...[
                    const SizedBox(height: 25),
                    Text(
                      'Masukkan PIN $_peranTerpilih',
                      style: const TextStyle(
                        color: darkBrown,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      obscureText: _sembunyikanPin,
                      maxLength: 6,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onSubmitted: (_) => _login(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: 'Masukkan 6 digit PIN',
                        prefixIcon: const Icon(
                          Icons.lock_outline_rounded,
                          color: brown,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _sembunyikanPin = !_sembunyikanPin;
                            });
                          },
                          icon: Icon(
                            _sembunyikanPin
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: brown,
                          ),
                        ),
                        filled: true,
                        fillColor: cream,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_pesanError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _pesanError!,
                        style: const TextStyle(
                          color: Colors.red,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 17),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brown,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        child: const Text(
                          'LOGIN',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _peranTerpilih = null;
                          _pinController.clear();
                          _pesanError = null;
                        });
                      },
                      child: const Text(
                        'Ganti Peran',
                        style: TextStyle(color: brown),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text(
                    'BOLON COFFEE © 2026',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.brown,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _kartuPeran(String peran, IconData icon) {
    final terpilih = _peranTerpilih == peran;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _pilihPeran(peran),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: terpilih
              ? lightBrown.withValues(alpha: 0.35)
              : cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: terpilih ? brown : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: brown, size: 27),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                peran,
                style: const TextStyle(
                  color: darkBrown,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Icon(
              terpilih
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: brown,
            ),
          ],
        ),
      ),
    );
  }
}
