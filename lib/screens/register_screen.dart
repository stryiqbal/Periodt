import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import 'home_screen.dart'; // Nanti kita buat setelah ini

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>(); // Untuk validasi form

  // Controllers
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Data default kesehatan wanita (Standard Medis)
  double _cycleLength = 28; // Default 28 hari
  double _periodLength = 5; // Default 5 hari

  bool _isLoading = false;

  // --- LOGIKA DAFTAR ---
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return; // Cek validasi dulu

    setState(() => _isLoading = true);

    try {
      // 1. Buat Akun di Auth
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // 2. Jika sukses, simpan data profil ke Realtime Database
      if (userCredential.user != null) {
        await DatabaseService().saveUserData(
          uid: userCredential.user!.uid,
          name: _nameController.text.trim(),
          cycleLength: _cycleLength.toInt(),
          periodLength: _periodLength.toInt(),
        );

        if (mounted) {
          // 3. Pindah ke Home & Hapus riwayat back button (agar tidak bisa balik ke login)
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const HomeScreen()),
                (route) => false,
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      String msg = "Gagal mendaftar";
      if (e.code == 'email-already-in-use') msg = "Email sudah terdaftar";
      if (e.code == 'weak-password') msg = "Password terlalu lemah";

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Buat Akun Baru", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Selamat Datang di Periodt.",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFFF5252)),
                ),
                const Text("Isi data dirimu untuk memulai prediksi."),
                const SizedBox(height: 30),

                // -- INPUT NAMA --
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: "Nama Panggilan"),
                  validator: (val) => val!.isEmpty ? "Nama wajib diisi" : null,
                ),
                const SizedBox(height: 16),

                // -- INPUT EMAIL --
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: "Email"),
                  validator: (val) => !val!.contains("@") ? "Email tidak valid" : null,
                ),
                const SizedBox(height: 16),

                // -- INPUT PASSWORD --
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: "Password"),
                  validator: (val) => val!.length < 6 ? "Minimal 6 karakter" : null,
                ),

                const SizedBox(height: 30),
                const Divider(),
                const SizedBox(height: 10),

                // -- SETUP SIKLUS (SLIDER) --
                // Ini UI UX yang bagus: Pakai Slider daripada ketik angka manual
                Text(
                  "Berapa rata-rata siklus haidmu?",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  "${_cycleLength.toInt()} Hari",
                  style: TextStyle(color: Color(0xFFFF5252), fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Slider(
                  value: _cycleLength,
                  min: 21,
                  max: 40,
                  divisions: 19,
                  activeColor: const Color(0xFFFF5252),
                  label: "${_cycleLength.toInt()} Hari",
                  onChanged: (val) => setState(() => _cycleLength = val),
                ),
                Text(
                  "Normalnya 28 hari. Dihitung dari hari pertama haid sampai hari pertama haid berikutnya.",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),

                const SizedBox(height: 20),

                Text(
                  "Berapa lama haid biasanya berlangsung?",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  "${_periodLength.toInt()} Hari",
                  style: TextStyle(color: Color(0xFFFF5252), fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Slider(
                  value: _periodLength,
                  min: 3,
                  max: 10,
                  divisions: 7,
                  activeColor: const Color(0xFFFF5252),
                  label: "${_periodLength.toInt()} Hari",
                  onChanged: (val) => setState(() => _periodLength = val),
                ),

                const SizedBox(height: 40),

                // -- TOMBOL DAFTAR --
                ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("Mulai Perjalanan Sehatmu", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}