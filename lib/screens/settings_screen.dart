import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _nameController = TextEditingController();
  double _cycleLength = 28;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // 1. Ambil Data Lama untuk ditampilkan
  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final ref = FirebaseDatabase.instance.ref('users/${user.uid}');
      final snapshot = await ref.get();
      if (snapshot.exists) {
        final data = snapshot.value as Map;
        setState(() {
          _nameController.text = data['name'] ?? "";
          _cycleLength = (data['cycleLength'] ?? 28).toDouble();
          _isLoading = false;
        });
      }
    }
  }

  // 2. Simpan Perubahan (UPDATE)
  Future<void> _saveChanges() async {
    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await FirebaseDatabase.instance.ref('users/${user.uid}').update({
          'name': _nameController.text.trim(),
          'cycleLength': _cycleLength.toInt(),
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Profil berhasil diperbarui!")),
          );
          Navigator.pop(context, true); // Kembali ke Home dengan sinyal 'true' (sukses)
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal menyimpan: $e")),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  // 3. Fungsi Logout
  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Pengaturan", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5252)))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Edit Profil", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            // Input Nama
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Nama Panggilan"),
            ),

            const SizedBox(height: 30),

            // Input Siklus
            Text("Rata-rata Siklus: ${_cycleLength.toInt()} Hari",
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Slider(
              value: _cycleLength,
              min: 21,
              max: 45,
              divisions: 24,
              activeColor: const Color(0xFFFF5252),
              label: "${_cycleLength.toInt()}",
              onChanged: (val) => setState(() => _cycleLength = val),
            ),
            const Text("Ubah ini jika prediksi tanggal haidmu sering meleset.",
                style: TextStyle(color: Colors.grey, fontSize: 12)),

            const SizedBox(height: 40),

            // Tombol Simpan
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveChanges,
                child: const Text("Simpan Perubahan"),
              ),
            ),

            const SizedBox(height: 40),
            const Divider(),

            // Tombol Logout (Pindah kesini biar rapi)
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text("Keluar Akun (Logout)", style: TextStyle(color: Colors.red)),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}