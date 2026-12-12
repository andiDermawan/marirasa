import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class NearbyStoresView {
  void showLoading();
  void hideLoading();
  void showStores(List<StoreModel> stores);
  void showFilters(List<String> filters, String selectedFilter);
}

class NearbyStoresPresenter extends BasePresenter<NearbyStoresView> {
  final CustomerRepository _customerRepo;
  final List<String> filters = ['Semua', 'Terdekat', 'Populer', 'Diskon', 'Bintang 4+'];
  String selectedFilter = 'Semua';

  NearbyStoresPresenter({CustomerRepository? customerRepo})
      : _customerRepo = customerRepo ?? CustomerRepository();

  Future<void> loadStores() async {
    view?.showLoading();
    final stores = await _customerRepo.getNearbyStores(filter: selectedFilter);
    view?.hideLoading();
    view?.showFilters(filters, selectedFilter);
    view?.showStores(stores);
  }

  void onFilterSelected(String filter) {
    selectedFilter = filter;
    loadStores();
  }
}

