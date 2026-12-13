import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/base_presenter.dart';

abstract class CustomerChatView {
  void showLoading();
  void hideLoading();
  void showChats(List<CustomerChatModel> chats);
}

class CustomerChatPresenter extends BasePresenter<CustomerChatView> {
  final CustomerRepository _customerRepo;
  List<CustomerChatModel> _allChats = [];
  String _currentQuery = '';

  CustomerChatPresenter({CustomerRepository? customerRepo})
    : _customerRepo = customerRepo ?? CustomerRepository() {
    _customerRepo.chatsNotifier.addListener(_onChatsChanged);
  }

  void _onChatsChanged() => loadChats();

  Future<void> loadChats() async {
    view?.showLoading();
    _allChats = await _customerRepo.getChats();
    view?.hideLoading();
    searchChats(_currentQuery);
  }

  void searchChats(String query) {
    _currentQuery = query;
    if (query.trim().isEmpty) {
      view?.showChats(_allChats);
      return;
    }
    final filtered = _allChats.where((c) {
      return c.sender.toLowerCase().contains(query.toLowerCase()) ||
          c.message.toLowerCase().contains(query.toLowerCase());
    }).toList();
    view?.showChats(filtered);
  }

  Future<void> markRead(String chatId) async {
    await _customerRepo.markChatRead(chatId);
  }

  Future<void> replyToChat(CustomerChatModel chat, String text) async {
    if (!chat.isCourier) return;
    await _customerRepo.addCustomerReply(
      recipientName: chat.sender,
      message: text,
      isCourier: true,
      orderId: chat.orderId,
      driverId: chat.driverId,
    );
  }

  @override
  void detachView() {
    _customerRepo.chatsNotifier.removeListener(_onChatsChanged);
    super.detachView();
  }
}
