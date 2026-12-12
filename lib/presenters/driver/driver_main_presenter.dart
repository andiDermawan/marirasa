import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverMainView {
  void showSelectedTab(int index);
  void updateOrdersBadge(int count);
}

class DriverMainPresenter extends BasePresenter<DriverMainView> {
  final DriverRepository _driverRepo;
  int currentIndex = 0;

  DriverMainPresenter({DriverRepository? driverRepo, int initialIndex = 0})
    : _driverRepo = driverRepo ?? DriverRepository(),
      currentIndex = initialIndex {
    _driverRepo.deliveriesNotifier.addListener(_refreshBadge);
  }

  Future<void> initialize() async {
    await _driverRepo.initialize();
    await _refreshBadge();
  }

  Future<void> _refreshBadge() async {
    final available = await _driverRepo.getAvailableDeliveries();
    final active = await _driverRepo.getActiveDeliveries();
    view?.updateOrdersBadge(available.length + active.length);
  }

  void selectTab(int index) {
    currentIndex = index;
    view?.showSelectedTab(index);
  }

  void openOrders() => selectTab(1);

  @override
  void detachView() {
    _driverRepo.deliveriesNotifier.removeListener(_refreshBadge);
    super.detachView();
  }
}
