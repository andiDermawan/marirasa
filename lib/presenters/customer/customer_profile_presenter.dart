import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerProfileView {
  void showProfile({
    required String name,
    required String phone,
    required double balance,
    required int coins,
  });
  void onLogout();
  void onSellerModeReady();
  void onSellerRegistrationRequired();
  void onSellerModeError();
  void onDriverModeReady();
  void onDriverRegistrationRequired();
  void onDriverModeError();
}

class CustomerProfilePresenter extends BasePresenter<CustomerProfileView> {
  final CustomerRepository _customerRepo;
  final AuthRepository _authRepo;
  bool _isSwitchingToSeller = false;
  bool _isSwitchingToDriver = false;

  CustomerProfilePresenter({
    CustomerRepository? customerRepo,
    AuthRepository? authRepo,
  }) : _customerRepo = customerRepo ?? CustomerRepository(),
       _authRepo = authRepo ?? AuthRepository() {
    _customerRepo.walletNotifier.addListener(loadProfile);
  }

  Future<void> loadProfile() async {
    await _customerRepo.initialize();
    final wallet = _customerRepo.getWalletInfo();
    final user = _authRepo.currentUser;
    view?.showProfile(
      name: user?.name ?? 'Andi Ulin',
      phone: user?.phone ?? '+62 812-3456-7890',
      balance: wallet.balance,
      coins: wallet.coins,
    );
  }

  Future<void> logout() async {
    await _authRepo.logout();
    view?.onLogout();
  }

  Future<void> switchToSellerMode() async {
    if (_isSwitchingToSeller) return;
    _isSwitchingToSeller = true;
    try {
      final user = _authRepo.currentUser;
      if (user == null || !user.canUseRole('seller')) {
        view?.onSellerRegistrationRequired();
        return;
      }

      final switched = await _authRepo.switchRole('seller');
      if (!switched) {
        view?.onSellerRegistrationRequired();
        return;
      }

      final sellerRepository = SellerRepository();
      await sellerRepository.activateForCurrentSeller();
      await sellerRepository.ensureStoreForCurrentSeller();
      view?.onSellerModeReady();
    } catch (_) {
      view?.onSellerModeError();
    } finally {
      _isSwitchingToSeller = false;
    }
  }

  Future<void> switchToDriverMode() async {
    if (_isSwitchingToDriver) return;
    _isSwitchingToDriver = true;
    try {
      final user = _authRepo.currentUser;
      if (user == null || !user.canUseRole('driver')) {
        view?.onDriverRegistrationRequired();
        return;
      }

      final switched = await _authRepo.switchRole('driver');
      if (!switched) {
        view?.onDriverRegistrationRequired();
        return;
      }

      await DriverRepository().activateForCurrentDriver();
      view?.onDriverModeReady();
    } catch (_) {
      view?.onDriverModeError();
    } finally {
      _isSwitchingToDriver = false;
    }
  }

  @override
  void detachView() {
    _customerRepo.walletNotifier.removeListener(loadProfile);
    super.detachView();
  }
}
