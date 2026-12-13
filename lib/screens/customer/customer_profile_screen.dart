import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/customer/customer_profile_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/screens/auth/welcome_screen.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class CustomerProfileScreen extends StatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen>
    implements CustomerProfileView {
  late final CustomerProfilePresenter _presenter;
  String _name = 'Pelanggan MariRasa';
  String _phone = '';
  double _balance = 0;
  int _coins = 0;

  @override
  void initState() {
    super.initState();
    _presenter = CustomerProfilePresenter()..attachView(this);
    _presenter.loadProfile();
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showProfile({
    required String name,
    required String phone,
    required double balance,
    required int coins,
  }) {
    if (mounted) {
      setState(() {
        _name = name;
        _phone = phone;
        _balance = balance;
        _coins = coins;
      });
    }
  }

  @override
  void onLogout() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  void _showTopUpDialog() {
    final amountCtrl = TextEditingController(text: '50000');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Isi Saldo Saldoku',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saldo saat ini: Rp${_formatPrice(_balance)}',
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [25000, 50000, 100000, 250000].map((nominal) {
                return ActionChip(
                  label: Text('Rp${_formatPrice(nominal.toDouble())}'),
                  onPressed: () => amountCtrl.text = nominal.toString(),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Top Up',
                prefixText: 'Rp ',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final raw = amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
              final amount = double.tryParse(raw) ?? 0;
              if (amount <= 0) return;
              final ok = await _presenter.topUpBalance(amount);
              if (!mounted || !ctx.mounted) return;
              Navigator.pop(ctx);
              if (ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Saldo bertambah Rp${_formatPrice(amount)}',
                    ),
                    backgroundColor: AppColors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text(
              'Isi Saldo',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ).whenComplete(amountCtrl.dispose);
  }

  String _formatPrice(double price) {
    final formatted = price.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < formatted.length; i++) {
      if (i > 0 && (formatted.length - i) % 3 == 0) buffer.write('.');
      buffer.write(formatted[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        leading: const Icon(
          Icons.location_on_outlined,
          color: AppColors.primary,
        ),
        title: const Text(
          'MariRasa',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(
              Icons.notifications_none,
              color: AppColors.primary,
              size: 24,
            ),
          ),
        ],
        elevation: 0.5,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Avatar & Name
            Row(
              children: [
                Stack(
                  children: [
                    ClipOval(
                      child: AppImage(
                        pathOrUrl: 'assets/images/user_avatar.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                        type: AppImageType.avatar,
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.edit,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _phone,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textGrey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Pelanggan',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Wallet & Coins row
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _showTopUpDialog,
                    child: _buildBalanceCard(
                      icon: Icons.account_balance_wallet,
                      iconColor: AppColors.primary,
                      iconBg: AppColors.primaryLight.withValues(alpha: 0.3),
                      title: 'Dompet anda',
                      amount: 'Rp${_formatPrice(_balance)}',
                      badgeLabel: '+ Isi Saldo',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildBalanceCard(
                    icon: Icons.monetization_on,
                    iconColor: const Color(0xFFFFB800),
                    iconBg: const Color(0xFFFFF7E0),
                    title: 'Koin anda',
                    amount: '$_coins',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Account settings list
            const Text(
              'Pengaturan Akun',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              child: Column(
                children: [
                  _buildSettingTile(
                    icon: Icons.location_on_outlined,
                    title: 'Alamat Saya',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.credit_card_outlined,
                    title: 'Metode Pembayaran',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.confirmation_number_outlined,
                    title: 'Voucher Saya',
                    badge: '3 Baru',
                    onTap: () {},
                  ),
                  const Divider(
                    color: AppColors.divider,
                    height: 1,
                    indent: 54,
                  ),
                  _buildSettingTile(
                    icon: Icons.help_outline,
                    title: 'Pusat Bantuan',
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Keluar button
            OutlinedButton.icon(
              onPressed: _presenter.logout,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.primary),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              icon: const Icon(
                Icons.logout,
                color: AppColors.primary,
                size: 20,
              ),
              label: const Text(
                'Keluar',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String amount,
    String? badgeLabel,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              if (badgeLabel != null)
                Text(
                  badgeLabel,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(color: AppColors.textGrey, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? badge,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textDark, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.textDark,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badge != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                badge,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(
            Icons.arrow_forward_ios,
            color: AppColors.textLight,
            size: 14,
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}
