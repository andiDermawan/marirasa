import 'package:flutter/material.dart';
import 'package:ui_marirasa/screens/auth/driver_login_screen.dart';
import 'package:ui_marirasa/screens/auth/register_screen.dart';
import 'package:ui_marirasa/screens/auth/seller_login_screen.dart';
import 'package:ui_marirasa/screens/customer/customer_main_screen.dart';
import 'package:ui_marirasa/presenters/auth/login_presenter.dart';
import 'package:ui_marirasa/widgets/wave_header.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> implements LoginView {
  final _emailCtrl = TextEditingController(text: 'demo@email.com');
  final _passwordCtrl = TextEditingController(text: 'password123');
  bool _rememberMe = true;
  bool _isLoading = false;
  late final LoginPresenter _presenter;

  @override
  void initState() {
    super.initState();
    _presenter = LoginPresenter()..attachView(this);
  }

  @override
  void dispose() {
    _presenter.detachView();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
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
  void onLoginSuccess(String role) {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CustomerMainScreen()),
      (route) => false,
    );
  }

  @override
  void onLoginError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: const Color(0xFFE94B64)),
    );
  }

  void _loginCustomer() {
    _presenter.login(_emailCtrl.text, _passwordCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight = constraints.maxHeight;
            final isCompact = availableHeight < 700;
            final double headerHeight = (availableHeight * (isCompact ? 0.26 : 0.30))
                .clamp(150.0, 250.0);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Topographic wave header with title overlaid at the bottom-left
                Stack(
                  children: [
                    TopographicWaveHeader(
                      height: headerHeight,
                      imagePath: 'assets/images/register_wave.png',
                      fit: BoxFit.fill,
                    ),
                    Positioned(
                      left: 24,
                      bottom: isCompact ? 6 : 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title "Login"
                          Text(
                            'Login',
                            style: TextStyle(
                              fontSize: isCompact ? 28 : 32,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF262626),
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Pink underline
                          Container(
                            width: 70,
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

                // Form content (fits in viewport without scrolling)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      24,
                      isCompact ? 10 : 18,
                      24,
                      isCompact ? 10 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Field 1: Email (single line, highlights pink/red when active)
                        _AuthUnderlineField(
                          label: 'Email',
                          controller: _emailCtrl,
                          prefixIcon: Icons.mail_outline,
                          hintText: 'demo@email.com',
                          keyboardType: TextInputType.emailAddress,
                          isCompact: isCompact,
                        ),
                        SizedBox(height: isCompact ? 14 : 18),

                        // Field 2: Password (single line, highlights pink/red when active)
                        _AuthUnderlineField(
                          label: 'Password',
                          controller: _passwordCtrl,
                          prefixIcon: Icons.lock_outline,
                          hintText: 'Masukkan Password Anda',
                          isPassword: true,
                          isCompact: isCompact,
                        ),
                        SizedBox(height: isCompact ? 10 : 14),

                        // Checkbox Ingat Saya & Lupa Password
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: GestureDetector(
                                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 16,
                                        height: 16,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          border: Border.all(
                                            color: const Color(0xFFE94B64),
                                            width: 1.5,
                                          ),
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                        alignment: Alignment.center,
                                        child: _rememberMe
                                            ? Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFE94B64),
                                                  borderRadius: BorderRadius.circular(1.5),
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Ingat Saya',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF262626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: GestureDetector(
                                  onTap: () {},
                                  child: const Text(
                                    'Lupa Password?',
                                    style: TextStyle(
                                      color: Color(0xFFE94B64),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: isCompact ? 18 : 24),

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          height: isCompact ? 46 : 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _loginCustomer,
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
                                    'Login',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 12 : 16),

                        // Belum punya Akun? Daftar
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Belum punya Akun? ',
                                  style: TextStyle(
                                    color: Color(0xFF888888),
                                    fontSize: 13,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const RegisterScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Daftar',
                                    style: TextStyle(
                                      color: Color(0xFFE94B64),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(),

                        // Portal Mitra Toko (subtle link)
                        Center(
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SellerLoginScreen(),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.storefront_outlined,
                              size: 16,
                              color: Color(0xFF9E9E9E),
                            ),
                            label: const Text(
                              'Masuk sebagai Mitra Toko',
                              style: TextStyle(
                                color: Color(0xFF9E9E9E),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Portal Kurir / Driver (subtle link)
                        Center(
                          child: TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DriverLoginScreen(),
                                ),
                              );
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.delivery_dining_outlined,
                              size: 16,
                              color: Color(0xFF9E9E9E),
                            ),
                            label: const Text(
                              'Masuk sebagai Kurir / Driver',
                              style: TextStyle(
                                color: Color(0xFF9E9E9E),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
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
  final bool isCompact;

  const _AuthUnderlineField({
    required this.label,
    required this.controller,
    required this.prefixIcon,
    required this.hintText,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.isCompact = false,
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
        SizedBox(height: widget.isCompact ? 6 : 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              widget.prefixIcon,
              size: 18,
              color: _isFocused ? const Color(0xFFE94B64) : const Color(0xFF666666),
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
                    color: _isFocused ? const Color(0xFFE94B64) : const Color(0xFFB0B0B0),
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
