import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? userData;
  List<dynamic> mutations = [];
  bool isLoading = true;
  final _idr = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    final profileRes = await ApiService.get('/profile');
    final mutRes = await ApiService.get('/mutations');
    if (!mounted) return;
    if (profileRes['code'] == 200) {
      setState(() {
        userData = profileRes['body']['data'];
        mutations = mutRes['code'] == 200 ? (mutRes['body']['data']['data'] ?? []) : [];
        isLoading = false;
      });
    } else {
      _logout();
    }
  }

  Future<void> _logout() async {
    await ApiService.post('/logout', {}, auth: true);
    await ApiService.clearToken();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthScreen()));
  }

  Future<void> _quickTopUp() async {
    final res = await ApiService.post('/deposit', {'amount': 500000}, auth: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['body']['message'] ?? 'Top-Up selesai')));
    _loadData();
  }
  void _showTransferDialog() {
    final rekCtrl = TextEditingController();
    final nomCtrl = TextEditingController();
    final pinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Transfer ZADELMA'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: rekCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'No. Rekening Tujuan')),
            TextField(controller: nomCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal (Min 10.000)')),
            TextField(controller: pinCtrl, obscureText: true, maxLength: 6, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'PIN (6 Digit)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final res = await ApiService.post('/transfer', {
                'destination_account_number': rekCtrl.text.trim(),
                'amount': double.tryParse(nomCtrl.text) ?? 0,
                'transaction_pin': pinCtrl.text.trim(),
              }, auth: true);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['body']['message'] ?? 'Selesai')));
              _loadData();
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final account = userData?['primary_account'];
    final balance = double.tryParse(account?['balance']?.toString() ?? '0') ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ZADELMA', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.5)),
        backgroundColor: const Color(0xFF0A2540),
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.logout), onPressed: _logout)],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF0A2540), Color(0xFF1E4E79)]),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Halo, ${userData?['name'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(_idr.format(balance), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        Text('No. Rekening: ${account?['account_number'] ?? '-'}', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _showTransferDialog,
                          icon: const Icon(Icons.send),
                          label: const Text('Transfer'),
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0A2540), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _quickTopUp,
                          icon: const Icon(Icons.add_circle_outline),
                          label: const Text('Top-Up 500rb'),
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Mutasi Terakhir', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (mutations.isEmpty) const Text('Belum ada transaksi.', style: TextStyle(color: Colors.grey)),
                  ...mutations.map((m) {
                    final isOut = m['sender_account_id'] == account?['id'];
                    final amt = double.tryParse(m['amount'].toString()) ?? 0;
                    return Card(
                      child: ListTile(
                        leading: Icon(isOut ? Icons.arrow_upward : Icons.arrow_downward, color: isOut ? Colors.red : Colors.green),
                        title: Text(m['description'] ?? m['type']),
                        subtitle: Text(m['reference_id'].toString().substring(0, 8).toUpperCase()),
                        trailing: Text('${isOut ? '-' : '+'} ${_idr.format(amt)}', style: TextStyle(fontWeight: FontWeight.bold, color: isOut ? Colors.red : Colors.green)),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }
}
