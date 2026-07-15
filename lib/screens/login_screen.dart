import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:nasi_kerabu_kachi_pos/providers/auth_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/web_network_image.dart';

/// Full-screen login screen with a navy radial-gradient background and a
/// centered white card containing role selector, staff ID, password fields,
/// and a sign-in button.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _staffIdController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'Cashier';
  bool _obscurePassword = true;

  @override
  void dispose() {
    _staffIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Sign-in handler
  // ---------------------------------------------------------------------------

  Future<void> _handleSignIn() async {
    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.login(
      _staffIdController.text,
      _passwordController.text,
      _selectedRole,
    );

    if (success && mounted) {
      Navigator.of(context).pushReplacementNamed('/dashboard');
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.6, 0.8),
            radius: 1.4,
            colors: [
              Color(0xFF2A3F55), // slightly lighter navy
              AppColors.navy,
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _buildLoginCard(),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Login card
  // ---------------------------------------------------------------------------

  Widget _buildLoginCard() {
    return Container(
      width: 420,
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Logo ──
          SizedBox(
            width: 100,
            height: 100,
            child: WebNetworkImage(
              url: 'https://firebasestorage.googleapis.com/v0/b/nasi-kerabu-kachi.firebasestorage.app/o/LOGO%2FGemini_Generated_Image_krt30okrt30okrt3-removebg-preview%201.png?alt=media&token=ef8604f7-1198-44ec-96df-83a8f8ee2bb5',
              fit: BoxFit.contain,
              fallback: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.restaurant, color: AppColors.white, size: 40),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ── Brand name ──
          Text(
            'Nasi Kerabu Kachi',
            style: GoogleFonts.inter(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),

          // ── POS TERMINAL label ──
          Text(
            'POS TERMINAL',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.gold,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 20),

          // ── Divider ──
          const Divider(color: AppColors.cardBorder, height: 1),
          const SizedBox(height: 24),

          // ── Role selector ──
          _buildRoleSelector(),
          const SizedBox(height: 24),

          // ── Staff ID ──
          _buildFieldLabel('STAFF ID'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _staffIdController,
            hint: 'STF001',
            obscure: false,
          ),
          const SizedBox(height: 20),

          // ── Password ──
          _buildFieldLabel('PASSWORD'),
          const SizedBox(height: 8),
          _buildTextField(
            controller: _passwordController,
            hint: '••••••',
            obscure: _obscurePassword,
            isPassword: true,
          ),
          const SizedBox(height: 8),

          // ── Error message ──
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              if (auth.errorMessage == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        size: 16, color: AppColors.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        auth.errorMessage!,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // ── Sign In button ──
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              return SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: auth.isLoading ? null : _handleSignIn,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.navy.withValues(alpha: 0.7),
                    disabledForegroundColor: AppColors.white.withValues(alpha: 0.7),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: auth.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          'Sign In',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Role selector (two side-by-side buttons)
  // ---------------------------------------------------------------------------

  Widget _buildRoleSelector() {
    return Row(
      children: [
        Expanded(child: _buildRoleButton('Cashier')),
        const SizedBox(width: 12),
        Expanded(child: _buildRoleButton('Manager')),
      ],
    );
  }

  Widget _buildRoleButton(String role) {
    final isSelected = _selectedRole == role;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
        // Clear any previous error when switching roles
        context.read<AuthProvider>().clearError();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.navy : AppColors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.navy : AppColors.cardBorder,
            width: 1.5,
          ),
        ),
        child: Center(
          child: Text(
            role,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isSelected ? AppColors.white : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Field label
  // ---------------------------------------------------------------------------

  Widget _buildFieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.navy,
          letterSpacing: 1,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Text field
  // ---------------------------------------------------------------------------

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: GoogleFonts.inter(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.inter(
          fontSize: 14,
          color: AppColors.textMuted,
        ),
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              )
            : null,
      ),
      onSubmitted: (_) => _handleSignIn(),
    );
  }
}
