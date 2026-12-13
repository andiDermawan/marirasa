import 'package:flutter/material.dart';
import 'package:ui_marirasa/presenters/driver/driver_main_presenter.dart';
import 'package:ui_marirasa/screens/driver/driver_chat_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_earnings_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_home_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_orders_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_profile_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class DriverMainScreen extends StatefulWidget {
  final int initialIndex;

  const DriverMainScreen({super.key, this.initialIndex = 0});

  @override
  State<DriverMainScreen> createState() => _DriverMainScreenState();
}

class _DriverMainScreenState extends State<DriverMainScreen>
    implements DriverMainView {
  late int _currentIndex;
  int _ordersBadgeCount = 0;
  int _chatBadgeCount = 0;
  late final DriverMainPresenter _presenter;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _presenter = DriverMainPresenter(initialIndex: widget.initialIndex)
      ..attachView(this);
    _screens = [
      DriverHomeScreen(onNavigateToOrders: _presenter.openOrders),
      const DriverOrdersScreen(),
      const DriverChatScreen(),
      const DriverEarningsScreen(),
      DriverProfileScreen(onNavigateToOrders: _presenter.openOrders),
    ];
    _presenter.initialize();
  }

  @override
  void dispose() {
    _presenter.detachView();
    super.dispose();
  }

  @override
  void showSelectedTab(int index) {
    if (mounted) setState(() => _currentIndex = index);
  }

  @override
  void updateOrdersBadge(int count) {
    if (mounted) setState(() => _ordersBadgeCount = count);
  }

  @override
  void updateChatBadge(int count) {
    if (mounted) setState(() => _chatBadgeCount = count);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _NavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    label: 'Beranda',
                    isActive: _currentIndex == 0,
                    onTap: () => _presenter.selectTab(0),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.delivery_dining_outlined,
                    activeIcon: Icons.delivery_dining,
                    label: 'Pengantaran',
                    isActive: _currentIndex == 1,
                    onTap: () => _presenter.selectTab(1),
                    badge: _ordersBadgeCount > 0 ? _ordersBadgeCount : null,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.chat_bubble_outline,
                    activeIcon: Icons.chat_bubble,
                    label: 'Pesan',
                    isActive: _currentIndex == 2,
                    onTap: () => _presenter.selectTab(2),
                    badge: _chatBadgeCount > 0 ? _chatBadgeCount : null,
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.account_balance_wallet_outlined,
                    activeIcon: Icons.account_balance_wallet,
                    label: 'Pendapatan',
                    isActive: _currentIndex == 3,
                    onTap: () => _presenter.selectTab(3),
                  ),
                ),
                Expanded(
                  child: _NavItem(
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    label: 'Profil',
                    isActive: _currentIndex == 4,
                    onTap: () => _presenter.selectTab(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final int? badge;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                color: isActive ? AppColors.primary : AppColors.textGrey,
                size: 24,
              ),
              if (badge != null)
                Positioned(
                  top: -4,
                  right: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$badge',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              color: isActive ? AppColors.primary : AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }
}
