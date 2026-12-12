import 'package:flutter/material.dart';
import 'package:ui_marirasa/screens/customer/customer_main_screen.dart';
import 'package:ui_marirasa/presenters/auth/register_presenter.dart';
import 'package:ui_marirasa/widgets/wave_header.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    implements RegisterView {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController(text: 'demo@email.com');
  final _phoneCtrl = TextEditingController(text: '+62 000-0000-000');
  final _passwordCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _isLoading = false;
  late final RegisterPresenter _presenter;

  @override
  void initState() {
    super.initState();
    _presenter = RegisterPresenter()..attachView(this);
  }

  @override
  void dispose() {
    _presenter.detachView();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  @override
  void showLoading() {
    if (mounted) setState(() => _isLoading = true);
  }

  @override
  void hideLoading() {
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void onRegisterSuccess() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const CustomerMainScreen()),
    );
  }

  @override
  void onRegisterError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFE94B64),
      ),
    );
  }

  void _onRegisterPressed() {
    if (_passwordCtrl.text.isNotEmpty &&
        _passwordCtrl.text != _confirmPassCtrl.text) {
      onRegisterError('Verifikasi Password tidak cocok');
      return;
    }
    _presenter.register(
      name: _nameCtrl.text,
      email: _emailCtrl.text.isNotEmpty ? _emailCtrl.text : 'demo@email.com',
      phone: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text : '081234567890',
      password: _passwordCtrl.text.isNotEmpty
          ? _passwordCtrl.text
          : 'password123',
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Topographic wave header with title overlaid at the bottom-left
              Stack(
                children: [
                  TopographicWaveHeader(
                    height: screenWidth * (295 / 393),
                    imagePath: 'assets/images/register_wave.png',
                  ),
                  Positioned(
                    left: 24,
                    bottom: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title "Daftar"
                        const Text(
                          'Daftar',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF262626),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Pink underline
                        Container(
                          width: 75,
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE94B64),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Form content
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AuthUnderlineField(
                      label: 'Nama Lengkap',
                      controller: _nameCtrl,
                      prefixIcon: Icons.person_outline,
                      hintText: 'Masukkan nama lengkap Anda',
                    ),
                    const SizedBox(height: 20),
                    // Field 1: Email (single line, dynamic active feedback)
                    _AuthUnderlineField(
                      label: 'Email',
                      controller: _emailCtrl,
                      prefixIcon: Icons.mail_outline,
                      hintText: 'demo@email.com',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 20),

                    // Field 2: Nomor Telpon (single line, dynamic active feedback)
                    _AuthUnderlineField(
                      label: 'Nomor Telpon',
                      controller: _phoneCtrl,
                      prefixIcon: Icons.stay_current_portrait_outlined,
                      hintText: '+62 000-0000-000',
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 20),

                    // Field 3: Password (single line, dynamic active feedback)
                    _AuthUnderlineField(
                      label: 'Password',
                      controller: _passwordCtrl,
                      prefixIcon: Icons.lock_outline,
                      hintText: 'Masukkan Password Anda',
                      isPassword: true,
                    ),
                    const SizedBox(height: 20),

                    // Field 4: Verifikasi Password (single line, dynamic active feedback)
                    _AuthUnderlineField(
                      label: 'Verifikasi Password',
                      controller: _confirmPassCtrl,
                      prefixIcon: Icons.lock_outline,
                      hintText: 'Verifikasi Password Anda',
                      isPassword: true,
                    ),
                    const SizedBox(height: 36),

                    // Create Acount Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _onRegisterPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE94B64),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Create Acount',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Saya sudah punya Akun! Login
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Saya sudah punya Akun! ',
                          style: TextStyle(
                            color: Color(0xFF888888),
                            fontSize: 13,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              color: Color(0xFFE94B64),
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom single-underline input field with active feedback color
class _AuthUnderlineField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final IconData prefixIcon;
  final String hintText;
  final bool isPassword;
  final TextInputType keyboardType;

  const _AuthUnderlineField({
    required this.label,
    required this.controller,
    required this.prefixIcon,
    required this.hintText,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
  });

  @override
  State<_AuthUnderlineField> createState() => _AuthUnderlineFieldState();
}

class _AuthUnderlineFieldState extends State<_AuthUnderlineField> {
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;
  bool _obscureText = true;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) {
        setState(() {
          _isFocused = _focusNode.hasFocus;
        });
      }
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF4A4A4A),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              widget.prefixIcon,
              size: 18,
              color: _isFocused
                  ? const Color(0xFFE94B64)
                  : const Color(0xFF666666),
            ),
            const SizedBox(width: 8),
            const Text(
              '|',
              style: TextStyle(
                color: Color(0xFFD8D8D8),
                fontSize: 16,
                fontWeight: FontWeight.w300,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: widget.isPassword ? _obscureText : false,
                keyboardType: widget.keyboardType,
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF2B2B2B),
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  hintText: widget.hintText,
                  hintStyle: const TextStyle(
                    color: Color(0xFF9E9E9E),
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            if (widget.isPassword)
              GestureDetector(
                onTap: () => setState(() => _obscureText = !_obscureText),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    _obscureText
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                    color: _isFocused
                        ? const Color(0xFFE94B64)
                        : const Color(0xFFB0B0B0),
                  ),
                ),
              ),
          ],
        ),
        // Single underline - active feedback color (E94B64), inactive grey (D8D8D8). No double lines.
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(top: 6),
          height: _isFocused ? 2.0 : 1.2,
          color: _isFocused ? const Color(0xFFE94B64) : const Color(0xFFD8D8D8),
        ),
      ],
    );
  }
}
