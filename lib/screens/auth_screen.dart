import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool isLoading = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  Future<void> _submit() async {
    setState(() => isLoading = true);
    try {
      final res = isLogin
          ? await ApiService.post('/login', {
              'email': _emailCtrl.text.trim(),
              'password': _passCtrl.text,
            })
          : await ApiService.post('/register', {
              'name': _nameCtrl.text.trim(),
              'email': _emailCtrl.text.trim(),
              'password': _passCtrl.text,
              'password_confirmation': _passCtrl.text,
              'transaction_pin': _pinCtrl.text.trim(),
            });

      if (!mounted) return;
      if (res['code'] == 200 || res['code'] == 201) {
        await ApiService.saveToken(res['body']['data']['access_token']);
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['body']['message'] ?? 'Terjadi kesalahan')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal terhubung ke server: $e')));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.account_balance, size: 64, color: Color(0xFF0A2540)),
                const SizedBox(height: 12),
                const Text('ZADELMA', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 2)),
                const SizedBox(height: 32),
                if (!isLogin) ...[
                  TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap', border: OutlineInputBorder())),
                  const SizedBox(height: 16),
                ],
                TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Kata Sandi (Min 8 karakter, huruf besar & angka)', border: OutlineInputBorder())),
                if (!isLogin) ...[
                  const SizedBox(height: 16),
                  TextField(controller: _pinCtrl, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Buat PIN Transaksi (6 Digit)', border: OutlineInputBorder())),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A2540), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(isLogin ? 'MASUK' : 'BUKA REKENING'),
                ),
                TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  child: Text(isLogin ? 'Belum punya rekening? Daftar sekarang' : 'Sudah punya rekening? Masuk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
