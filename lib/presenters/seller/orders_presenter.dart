import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class OrdersView {
  void showLoading();
  void hideLoading();
  void showOrders(List<OrderModel> orders);
  void showTabs(List<String> tabs, int selectedIndex);
  void showMessage(String message);
}

class OrdersPresenter extends BasePresenter<OrdersView> {
  final SellerRepository _sellerRepo;
  final List<String> tabs = ['Baru', 'Diproses', 'Siap Diambil', 'Selesai'];
  int selectedTabIndex = 0;

  OrdersPresenter({SellerRepository? sellerRepo})
    : _sellerRepo = sellerRepo ?? SellerRepository() {
    _sellerRepo.ordersNotifier.addListener(_onOrdersChanged);
  }

  void _onOrdersChanged() => loadOrders();

  @override
  void detachView() {
    _sellerRepo.ordersNotifier.removeListener(_onOrdersChanged);
    super.detachView();
  }

  Future<void> loadOrders() async {
    view?.showLoading();
    final currentStatus = tabs[selectedTabIndex];
    final orders = await _sellerRepo.getOrdersByStatus(currentStatus);
    view?.hideLoading();
    view?.showTabs(tabs, selectedTabIndex);
    view?.showOrders(orders);
  }

  void onTabChanged(int index) {
    selectedTabIndex = index;
    loadOrders();
  }

  Future<void> acceptOrder(String orderId) async {
    await _sellerRepo.updateOrderStatus(orderId, 'Diproses');
    view?.showMessage('Pesanan diterima dan mulai diproses');
    await loadOrders();
  }

  Future<void> readyOrder(String orderId) async {
    await _sellerRepo.updateOrderStatus(orderId, 'Siap Diambil');
    view?.showMessage('Pesanan siap diambil kurir');
    await loadOrders();
  }

  Future<void> completeOrder(String orderId) async {
    await _sellerRepo.updateOrderStatus(orderId, 'Selesai');
    view?.showMessage('Pesanan selesai');
    await loadOrders();
  }

  Future<void> rejectOrder(String orderId) async {
    await _sellerRepo.rejectOrder(orderId);
    view?.showMessage('Pesanan ditolak');
    await loadOrders();
  }

  int getCountForTab(String tab) {
    return _sellerRepo.getOrderCountByStatus(tab);
  }
}
