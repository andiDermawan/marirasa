import 'package:flutter/material.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/presenters/customer/customer_chat_presenter.dart';
import 'package:ui_marirasa/theme/app_theme.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/widgets/app_image.dart';

class CustomerChatScreen extends StatefulWidget {
  const CustomerChatScreen({super.key});

  @override
  State<CustomerChatScreen> createState() => _CustomerChatScreenState();
}

class _CustomerChatScreenState extends State<CustomerChatScreen>
    implements CustomerChatView {
  late final CustomerChatPresenter _presenter;
  List<CustomerChatModel> _chats = [];
  bool _isLoading = false;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _presenter = CustomerChatPresenter()..attachView(this);
    _presenter.loadChats();
  }

  @override
  void dispose() {
    _presenter.detachView();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void showLoading() {
    if (mounted) setState(() => _isLoading = true);
  }

  @override
  void hideLoading() {
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  void showChats(List<CustomerChatModel> chats) {
    if (mounted) setState(() => _chats = chats);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        title: const Text(
          'Pesan',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.notifications_outlined, color: AppColors.primary, size: 26),
          ),
        ],
        elevation: 0.5,
      ),
      body: Column(
        children: [
          // Search input
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0F0F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _presenter.searchChats,
                decoration: const InputDecoration(
                  hintText: 'Cari pesan atau toko...',
                  hintStyle: TextStyle(color: AppColors.textGrey, fontSize: 13),
                  prefixIcon: Icon(Icons.search, color: AppColors.textGrey, size: 20),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // Messages list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _chats.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada pesan',
                          style: TextStyle(color: AppColors.textGrey, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _chats.length,
                        itemBuilder: (context, index) {
                          final chat = _chats[index];
                          return _buildChatCard(context, chat);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatCard(BuildContext context, CustomerChatModel chat) {
    return GestureDetector(
      onTap: () => _openChatDetail(chat),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Avatar with badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: AppImage(
                  pathOrUrl: chat.avatarPath.isNotEmpty
                      ? chat.avatarPath
                      : 'assets/images/profil_sistem.png',
                  width: 50,
                  height: 50,
                  fit: BoxFit.cover,
                  type: AppImageType.avatar,
                ),
              ),
              if (chat.isMerchant)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.storefront, color: Colors.white, size: 10),
                  ),
                ),
              if (chat.isCourier)
                Positioned(
                  bottom: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: AppColors.blue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.two_wheeler, color: Colors.white, size: 10),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),

          // Message preview
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      chat.sender,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      chat.time,
                      style: const TextStyle(
                        color: AppColors.textLight,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (chat.isCourier && !chat.isRead)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.done_all, color: AppColors.textGrey, size: 14),
                      ),
                    Expanded(
                      child: Text(
                        chat.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textGrey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Unread indicator
          if (!chat.isRead) ...[
            const SizedBox(width: 8),
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    ),
    );
  }

  void _openChatDetail(CustomerChatModel chat) {
    _presenter.markRead(chat.id);
    final replyCtrl = TextEditingController();
    final hasOrderThread =
        chat.isCourier && chat.orderId != null && chat.orderId!.isNotEmpty;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AppImage(
                      pathOrUrl: chat.avatarPath.isNotEmpty
                          ? chat.avatarPath
                          : 'assets/images/profil_sistem.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      type: AppImageType.avatar,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chat.sender,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          hasOrderThread
                              ? '${chat.time} • #${chat.orderId}'
                              : chat.time,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (hasOrderThread)
                ValueListenableBuilder<int>(
                  valueListenable: DriverRepository().chatNotifier,
                  builder: (_, _, _) {
                    final thread = DriverRepository().getMessagesForOrderSync(
                      chat.orderId!,
                    );
                    if (thread.isEmpty) {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          chat.message,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textDark,
                            height: 1.4,
                          ),
                        ),
                      );
                    }
                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: thread.length,
                        itemBuilder: (_, idx) {
                          final msg = thread[idx];
                          final isFromCustomer = msg['isCourier'] != true;
                          return Align(
                            alignment: isFromCustomer
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isFromCustomer
                                    ? AppColors.primary
                                    : AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: isFromCustomer
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    msg['message']?.toString() ?? '',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isFromCustomer
                                          ? Colors.white
                                          : AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    msg['time']?.toString() ?? '',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: isFromCustomer
                                          ? Colors.white70
                                          : AppColors.textGrey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    chat.message,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textDark,
                      height: 1.4,
                    ),
                  ),
                ),
              if (chat.isCourier) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: replyCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Tulis balasan ke kurir...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.send, color: AppColors.primary),
                      onPressed: () async {
                        final text = replyCtrl.text.trim();
                        if (text.isEmpty) return;
                        replyCtrl.clear();
                        await _presenter.replyToChat(chat, text);
                      },
                    ),
                  ],
                ),
              ] else if (chat.isMerchant) ...[
                const SizedBox(height: 12),
                const Text(
                  'Pesan otomatis dari toko. Fitur chat langsung dengan Mitra Toko belum tersedia.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textGrey,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ).whenComplete(replyCtrl.dispose);
  }
}

