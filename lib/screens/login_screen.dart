import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../utils/theme.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_text_field.dart';
import 'register_screen.dart';
import 'main_page.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  void _login() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.login(
        _emailController.text,
        _passwordController.text,
      );

      if (success && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainPage()),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login gagal. Periksa email dan password.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA), // Background off-white bersih
      body: Stack(
        children: [
          // 1. Background Image (Rumah/Apartemen Modern) di pojok kanan atas
          Positioned(
            top: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.45, // Hanya sampai tengah
            width: MediaQuery.of(context).size.width * 0.8,
            child: ShaderMask(
              shaderCallback: (rect) {
                return const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Colors.black,
                    Colors.transparent,
                  ],
                  stops: [0.3, 0.8],
                ).createShader(rect);
              },
              blendMode: BlendMode.dstIn,
              child: Image.network(
                'https://images.unsplash.com/photo-1582268611958-ebfd161ef9cf?q=80&w=1000', // Gambar apartemen putih bersih
                fit: BoxFit.cover,
                alignment: Alignment.topRight,
              ),
            ),
          ),
          
          // Layer gradient tambahan agar sisi kiri benar-benar putih/off-white
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.2, 0.6],
                  colors: [
                    const Color(0xFFF8F9FA),
                    const Color(0xFFF8F9FA).withOpacity(0),
                  ],
                ),
              ),
            ),
          ),

          // 2. Konten Utama
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, // Rata kiri total
                    children: [
                      const SizedBox(height: 50),
                      
                      // Logo Icon (Ikon Atap Hijau)
                      const Icon(
                        Icons.home_work_rounded,
                        color: AppTheme.primary,
                        size: 72, // Diperbesar sesuai permintaan
                      ),
                      
                      // Brand Name (Hitam agak Hijau Gelap)
                      const Text(
                        'KostKu',
                        style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0A2E1A), // Hitam Hijau Gelap
                          letterSpacing: -1.5,
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                      
                      // Tagline
                      const Text(
                        'Temukan kost terbaik\nuntuk kamu',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF556B5D), // Abu-abu kehijauan
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      const Text(
                        'Masuk untuk melanjutkan',
                        style: TextStyle(
                          color: Color(0xFF7D8A81),
                          fontSize: 15,
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Form Input (Tanpa Container Putih/Shadow)
                      CustomTextField(
                        label: 'Email',
                        hint: 'Email',
                        controller: _emailController,
                        prefixIcon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) => value!.isEmpty ? 'Wajib diisi' : null,
                      ),
                      
                      CustomTextField(
                        label: 'Password',
                        hint: 'Password',
                        controller: _passwordController,
                        isPassword: true,
                        prefixIcon: Icons.lock_outline,
                        validator: (value) => value!.isEmpty ? 'Wajib diisi' : null,
                      ),
                      
                      Align(
                        alignment: Alignment.centerRight,
                        child: Transform.translate(
                          offset: const Offset(0, -12),
                          child: TextButton(
                            onPressed: () {},
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 0),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Lupa Password?',
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 0),
                      
                      // Tombol Masuk
                      Consumer<AuthProvider>(
                        builder: (context, auth, _) => CustomButton(
                          text: 'Login',
                          isLoading: auth.isLoading,
                          verticalPadding: 16,
                          onPressed: _login,
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Footer Daftar
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(color: Color(0xFF7D8A81)),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const RegisterScreen()),
                              ),
                              child: const Text(
                                'Daftar Sekarang',
                                style: TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
