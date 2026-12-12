import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class StoreProfileView {
  void showProfileData(StoreProfileData data);
  void onSaveSuccess(String message);
  void onCustomerModeReady();
  void onDriverModeReady();
  void onDriverRegistrationRequired();
}

class StoreProfilePresenter extends BasePresenter<StoreProfileView> {
  final SellerRepository _sellerRepo;
  final AuthRepository _authRepo;
  final CustomerRepository _customerRepo;

  StoreProfilePresenter({
    SellerRepository? sellerRepo,
    AuthRepository? authRepo,
    CustomerRepository? customerRepo,
  }) : _sellerRepo = sellerRepo ?? SellerRepository(),
       _authRepo = authRepo ?? AuthRepository(),
       _customerRepo = customerRepo ?? CustomerRepository();

  void loadProfile() {
    final profile = _sellerRepo.getStoreProfile();
    view?.showProfileData(profile);
  }

  Future<void> updateStoreInfo({
    required String name,
    required String category,
    required String description,
    required String address,
    required String phone,
    required bool isHalal,
  }) async {
    final profile = _sellerRepo.getStoreProfile();
    profile.name = name;
    profile.category = category;
    profile.description = description;
    profile.address = address;
    profile.phone = phone;
    profile.isHalalCertified = isHalal;
    await _sellerRepo.updateStoreProfile(profile);
    view?.showProfileData(profile);
    view?.onSaveSuccess('Informasi toko berhasil disimpan');
  }

  Future<void> toggleStoreOpen(bool isOpen) async {
    final profile = _sellerRepo.getStoreProfile();
    profile.isOpen = isOpen;
    await _sellerRepo.updateStoreProfile(profile);
    view?.showProfileData(profile);
  }

  Future<void> switchToCustomerMode() async {
    final switched = await _authRepo.switchRole('customer');
    if (!switched) return;
    await _customerRepo.activateForCurrentUser();
    view?.onCustomerModeReady();
  }

  Future<void> switchToDriverMode() async {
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
  }
}
