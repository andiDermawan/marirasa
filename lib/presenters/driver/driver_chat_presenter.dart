import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/models/driver_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class DriverChatView {
  void showLoading();
  void hideLoading();
  void showThreads(List<DriverChatThreadModel> threads);
}

class DriverChatPresenter extends BasePresenter<DriverChatView> {
  final DriverRepository _driverRepo;
  List<DriverChatThreadModel> _allThreads = [];
  String _currentQuery = '';

  DriverChatPresenter({DriverRepository? driverRepo})
    : _driverRepo = driverRepo ?? DriverRepository() {
    _driverRepo.chatNotifier.addListener(_onChanged);
    _driverRepo.deliveriesNotifier.addListener(_onChanged);
  }

  void _onChanged() => loadThreads();

  Future<void> loadThreads() async {
    view?.showLoading();
    _allThreads = await _driverRepo.getChatThreads();
    view?.hideLoading();
    searchThreads(_currentQuery);
  }

  void searchThreads(String query) {
    _currentQuery = query;
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) {
      view?.showThreads(_allThreads);
      return;
    }
    final filtered = _allThreads.where((t) {
      return t.customerName.toLowerCase().contains(trimmed) ||
          t.orderId.toLowerCase().contains(trimmed) ||
          t.storeName.toLowerCase().contains(trimmed) ||
          t.lastMessage.toLowerCase().contains(trimmed);
    }).toList();
    view?.showThreads(filtered);
  }

  @override
  void detachView() {
    _driverRepo.chatNotifier.removeListener(_onChanged);
    _driverRepo.deliveriesNotifier.removeListener(_onChanged);
    super.detachView();
  }
}
