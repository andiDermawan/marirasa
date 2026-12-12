import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverProfileView {
  void showProfile(DriverProfileData profile, {required bool canUseSellerMode});
  void onSaveSuccess(String message);
  void onCustomerModeReady();
  void onSellerModeReady();
}

class DriverProfilePresenter extends BasePresenter<DriverProfileView> {
  final DriverRepository _driverRepo;
  final AuthRepository _authRepo;
  final CustomerRepository _customerRepo;
  final SellerRepository _sellerRepo;

  DriverProfilePresenter({
    DriverRepository? driverRepo,
    AuthRepository? authRepo,
    CustomerRepository? customerRepo,
    SellerRepository? sellerRepo,
  }) : _driverRepo = driverRepo ?? DriverRepository(),
       _authRepo = authRepo ?? AuthRepository(),
       _customerRepo = customerRepo ?? CustomerRepository(),
       _sellerRepo = sellerRepo ?? SellerRepository() {
    _driverRepo.profileNotifier.addListener(_onProfileChanged);
  }

  void _onProfileChanged() => loadProfile();

  Future<void> loadProfile() async {
    await _driverRepo.initialize();
    final profile = _driverRepo.getDriverProfile();
    final canSell = _authRepo.currentUser?.canUseRole('seller') ?? false;
    view?.showProfile(profile, canUseSellerMode: canSell);
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
    required String serviceArea,
  }) async {
    final current = _driverRepo.getDriverProfile();
    current
      ..name = name.trim()
      ..phone = phone.trim()
      ..vehicleType = vehicleType.trim()
      ..vehicleName = vehicleName.trim()
      ..plateNumber = plateNumber.trim().toUpperCase()
      ..serviceArea = serviceArea.trim();
    await _driverRepo.updateDriverProfile(current);
    final canSell = _authRepo.currentUser?.canUseRole('seller') ?? false;
    view?.showProfile(current, canUseSellerMode: canSell);
    view?.onSaveSuccess('Informasi kurir & kendaraan berhasil disimpan');
  }

  Future<void> switchToCustomerMode() async {
    final switched = await _authRepo.switchRole('customer');
    if (!switched) return;
    await _customerRepo.activateForCurrentUser();
    view?.onCustomerModeReady();
  }

  Future<void> switchToSellerMode() async {
    final switched = await _authRepo.switchRole('seller');
    if (!switched) return;
    await _customerRepo.activateForCurrentUser();
    await _sellerRepo.activateForCurrentSeller();
    await _sellerRepo.ensureStoreForCurrentSeller();
    view?.onSellerModeReady();
  }

  @override
  void detachView() {
    _driverRepo.profileNotifier.removeListener(_onProfileChanged);
    super.detachView();
  }
}
