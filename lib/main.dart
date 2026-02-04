import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart'; // Penting untuk format tanggal Indonesia
import 'screens/splash_screen.dart'; // Kita mulai dari Splash Screen

void main() async {
  // 1. Pastikan engine Flutter siap
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Koneksi ke Firebase
  await Firebase.initializeApp();

  // 3. Load format tanggal Indonesia (Mengatasi error LocaleDataException)
  await initializeDateFormatting('id_ID', null);

  // 4. Jalankan Aplikasi
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Periodt.',
      debugShowCheckedModeBanner: false, // Menghilangkan pita "Debug" di pojok kanan atas

      // --- PENGATURAN TEMA (Warna & Font) ---
      theme: ThemeData(
        // Menggunakan font Google "Poppins"
        textTheme: GoogleFonts.poppinsTextTheme(),

        // Warna Utama: Merah Cerah (#FF5252)
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5252),
          primary: const Color(0xFFFF5252),
          secondary: const Color(0xFFFF8A80),
        ),

        // Desain Kolom Input (Agar tumpul dan rapi)
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey[100],
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        ),

        // Desain Tombol Utama
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF5252), // Warna Merah
            foregroundColor: Colors.white, // Teks Putih
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),

        useMaterial3: true, // Menggunakan desain Material 3 terbaru
      ),

      // --- HALAMAN PERTAMA ---
      // Kita panggil SplashScreen dulu, bukan LoginScreen.
      // SplashScreen yang nanti akan menentukan mau ke Home atau ke Login.
      home: const SplashScreen(),
    );
  }
}