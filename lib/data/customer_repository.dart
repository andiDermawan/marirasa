import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/model_codec.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/models/models.dart';

class InsufficientWalletBalanceException implements Exception {
  final double requiredAmount;
  final double availableBalance;

  const InsufficientWalletBalanceException({
    required this.requiredAmount,
    required this.availableBalance,
  });
}

class OrderValidationException implements Exception {
  final String message;

  const OrderValidationException(this.message);
}

class CustomerRepository {
  static final CustomerRepository _instance = CustomerRepository._internal();
  factory CustomerRepository() => _instance;
  CustomerRepository._internal();

  List<StoreModel> _stores = List.from(mockStores);
  List<ProductItemModel> _products = List.from(mockCustomerProducts);
  List<CustomerOrderModel> _activeOrders = List.from(mockActiveOrders);
  List<CustomerOrderModel> _historyOrders = List.from(mockHistoryOrders);
  List<CustomerChatModel> _chats = List.from(mockCustomerChats);
  final Map<String, Map<String, dynamic>> _reviews = {};
  String _customerOwnerId = 'guest';
  Future<void>? _initialization;
  bool _initialized = false;

  final ValueNotifier<int> walletNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> chatsNotifier = ValueNotifier<int>(0);

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    _stores = List.from(mockStores);
    _products = List.from(mockCustomerProducts);
    _activeOrders = List.from(mockActiveOrders);
    _historyOrders = List.from(mockHistoryOrders);
    _chats = List.from(mockCustomerChats);
    _reviews.clear();
    _customerOwnerId = 'guest';
    _walletData = null;
    _cartStore = null;
    _cartItems.clear();
    cartCountNotifier.value = 0;
    _initialization = null;
    _initialized = false;
  }

  Future<void> _loadFromDatabase() async {
    final database = LocalDatabase.instance;
    await database.initialize();
    _customerOwnerId = AuthRepository().currentUser?.id ?? 'guest';
    _activeOrders = _initialActiveOrdersFor(_customerOwnerId);
    _historyOrders = _initialHistoryOrdersFor(_customerOwnerId);
    _chats = _initialChatsFor(_customerOwnerId);
    final stores = await database.readJson('customer.stores');
    final products = await database.readJson('customer.products');
    final activeOrders = await database.readJson(_userDataKey('active_orders'));
    final historyOrders = await database.readJson(
      _userDataKey('history_orders'),
    );
    final chats = await database.readJson(_userDataKey('chats'));
    final cart = await database.readJson(_userDataKey('cart'));
    final wallet = await database.readJson(_userDataKey('wallet'));
    final reviews = await database.readJson('customer.reviews');
    if (reviews is Map) {
      _reviews.clear();
      reviews.forEach((key, value) {
        if (value is Map) {
          _reviews[key.toString()] = Map<String, dynamic>.from(value);
        }
      });
    }
    if (stores is List) {
      _stores = stores
          .map(
            (entry) => ModelCodec.storeFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
      // Persist seller ownership added by the multi-store upgrade.
      await _persistStores();
    } else {
      await _persistStores();
    }
    if (products is List) {
      _products = products
          .map(
            (entry) => ModelCodec.productFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
      // Older catalog rows did not contain a storeId. The codec assigns their
      // legacy store and this write completes the one-time migration.
      await _persistProducts();
    } else {
      await _persistProducts();
    }
    if (activeOrders is List) {
      _activeOrders = _decodeCustomerOrders(activeOrders);
    } else {
      await _persistActiveOrders();
    }
    if (historyOrders is List) {
      _historyOrders = _decodeCustomerOrders(historyOrders);
    } else {
      await _persistHistoryOrders();
    }
    if (chats is List) {
      _chats = chats
          .map(
            (entry) => ModelCodec.chatFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          )
          .toList();
    } else {
      await _persistChats();
    }
    final defaultWallet = _initialWalletFor(_customerOwnerId);
    if (wallet is Map) {
      final savedWallet = Map<String, dynamic>.from(wallet);
      _walletData = CustomerWalletInfo(
        balance:
            (savedWallet['balance'] as num?)?.toDouble() ?? defaultWallet.balance,
        coins: (savedWallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
        vouchersCount:
            (savedWallet['vouchersCount'] as num?)?.toInt() ??
            defaultWallet.vouchersCount,
      );
    } else {
      _walletData = defaultWallet;
      await _persistWallet();
    }
    if (cart is Map) {
      final savedCart = Map<String, dynamic>.from(cart);
      final store = savedCart['store'];
      _cartStore = store == null
          ? null
          : ModelCodec.storeFromJson(Map<String, dynamic>.from(store as Map));
      _cartItems
        ..clear()
        ..addAll(
          ((savedCart['items'] as List?) ?? const []).map(
            (entry) => ModelCodec.cartItemFromJson(
              Map<String, dynamic>.from(entry as Map),
            ),
          ),
        );
      cartCountNotifier.value = cartCount;
    }
  }

  Future<void> _persistStores() => LocalDatabase.instance.writeJson(
    'customer.stores',
    _stores.map(ModelCodec.storeToJson).toList(),
  );

  Future<void> _persistProducts() => LocalDatabase.instance.writeJson(
    'customer.products',
    _products.map(ModelCodec.productToJson).toList(),
  );

  Future<void> _persistActiveOrders() => LocalDatabase.instance.writeJson(
    _userDataKey('active_orders'),
    _activeOrders.map(ModelCodec.customerOrderToJson).toList(),
  );

  Future<void> _persistHistoryOrders() => LocalDatabase.instance.writeJson(
    _userDataKey('history_orders'),
    _historyOrders.map(ModelCodec.customerOrderToJson).toList(),
  );

  Future<void> _persistChats() => LocalDatabase.instance.writeJson(
    _userDataKey('chats'),
    _chats.map(ModelCodec.chatToJson).toList(),
  );

  Future<void> _persistCart() => LocalDatabase.instance.writeJson(
    _userDataKey('cart'),
    {
      'store': _cartStore == null ? null : ModelCodec.storeToJson(_cartStore!),
      'items': _cartItems.map(ModelCodec.cartItemToJson).toList(),
    },
  );

  Future<void> _persistWallet() {
    final wallet = getWalletInfo();
    return LocalDatabase.instance.writeJson(_userDataKey('wallet'), {
      'balance': wallet.balance,
      'coins': wallet.coins,
      'vouchersCount': wallet.vouchersCount,
    });
  }

  String _userDataKey(String name) => 'customer.user.$_customerOwnerId.$name';

  List<CustomerOrderModel> _decodeCustomerOrders(Object? data) => (data as List)
      .map(
        (entry) => ModelCodec.customerOrderFromJson(
          Map<String, dynamic>.from(entry as Map),
        ),
      )
      .toList();

  bool _isDemoCustomer(String ownerId) =>
      ownerId == 'guest' || ownerId == 'usr_001';

  CustomerWalletInfo _initialWalletFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? _demoWallet
      : const CustomerWalletInfo(balance: 0, coins: 0, vouchersCount: 0);

  List<CustomerChatModel> _initialChatsFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockCustomerChats)
      : <CustomerChatModel>[];

  List<CustomerOrderModel> _initialActiveOrdersFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockActiveOrders)
      : <CustomerOrderModel>[];

  List<CustomerOrderModel> _initialHistoryOrdersFor(String ownerId) =>
      _isDemoCustomer(ownerId)
      ? List.from(mockHistoryOrders)
      : <CustomerOrderModel>[];

  Future<void> activateForCurrentUser() async {
    await initialize();
    final nextOwnerId = AuthRepository().currentUser?.id ?? 'guest';
    if (nextOwnerId == _customerOwnerId) return;

    _customerOwnerId = nextOwnerId;
    final database = LocalDatabase.instance;
    final activeOrders = await database.readJson(_userDataKey('active_orders'));
    final historyOrders = await database.readJson(
      _userDataKey('history_orders'),
    );
    final chats = await database.readJson(_userDataKey('chats'));
    final wallet = await database.readJson(_userDataKey('wallet'));
    final cart = await database.readJson(_userDataKey('cart'));
    _activeOrders = activeOrders is List
        ? _decodeCustomerOrders(activeOrders)
        : _initialActiveOrdersFor(nextOwnerId);
    _historyOrders = historyOrders is List
        ? _decodeCustomerOrders(historyOrders)
        : _initialHistoryOrdersFor(nextOwnerId);
    _chats = chats is List
        ? chats
              .map(
                (entry) => ModelCodec.chatFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : _initialChatsFor(nextOwnerId);
    final defaultWallet = _initialWalletFor(nextOwnerId);
    _walletData = wallet is Map
        ? CustomerWalletInfo(
            balance:
                (wallet['balance'] as num?)?.toDouble() ?? defaultWallet.balance,
            coins: (wallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
            vouchersCount:
                (wallet['vouchersCount'] as num?)?.toInt() ??
                defaultWallet.vouchersCount,
          )
        : defaultWallet;
    _cartStore = null;
    _cartItems.clear();
    if (cart is Map) {
      final savedCart = Map<String, dynamic>.from(cart);
      final store = savedCart['store'];
      _cartStore = store == null
          ? null
          : ModelCodec.storeFromJson(Map<String, dynamic>.from(store as Map));
      _cartItems.addAll(
        ((savedCart['items'] as List?) ?? const []).map(
          (entry) => ModelCodec.cartItemFromJson(
            Map<String, dynamic>.from(entry as Map),
          ),
        ),
      );
    }
    cartCountNotifier.value = cartCount;
    ordersNotifier.value++;
    walletNotifier.value++;
    if (activeOrders is! List) await _persistActiveOrders();
    if (historyOrders is! List) await _persistHistoryOrders();
    if (chats is! List) await _persistChats();
    if (wallet is! Map) await _persistWallet();
    if (cart is! Map) await _persistCart();
  }

  final CustomerWalletInfo _demoWallet = const CustomerWalletInfo(
    balance: 125000,
    coins: 3450,
    vouchersCount: 3,
  );
  CustomerWalletInfo? _walletData;

  CustomerWalletInfo getWalletInfo() =>
      _walletData ?? _initialWalletFor(_customerOwnerId);

  Future<bool> topUpWallet(double amount) async {
    await activateForCurrentUser();
    if (amount <= 0) return false;
    final previousWallet = _walletData;
    final currentWallet = getWalletInfo();
    _walletData = CustomerWalletInfo(
      balance: currentWallet.balance + amount,
      coins: currentWallet.coins,
      vouchersCount: currentWallet.vouchersCount,
    );
    try {
      await _persistWallet();
    } catch (_) {
      _walletData = previousWallet;
      rethrow;
    }
    walletNotifier.value++;
    return true;
  }

  void _ensureWalletCanPay(String paymentMethod, double amount) {
    final currentWallet = getWalletInfo();
    if (paymentMethod == 'Saldoku') {
      if (currentWallet.balance + 0.0001 < amount) {
        throw InsufficientWalletBalanceException(
          requiredAmount: amount,
          availableBalance: currentWallet.balance,
        );
      }
      return;
    }
    if (paymentMethod == 'Koin') {
      if (currentWallet.coins < amount.round()) {
        throw InsufficientWalletBalanceException(
          requiredAmount: amount,
          availableBalance: currentWallet.coins.toDouble(),
        );
      }
    }
  }

  Future<void> _chargeWallet(String paymentMethod, double amount) async {
    if (paymentMethod != 'Saldoku' && paymentMethod != 'Koin') return;

    final previousWallet = _walletData;
    final currentWallet = getWalletInfo();
    _ensureWalletCanPay(paymentMethod, amount);

    _walletData = CustomerWalletInfo(
      balance: paymentMethod == 'Saldoku'
          ? currentWallet.balance - amount
          : currentWallet.balance,
      coins: paymentMethod == 'Koin'
          ? currentWallet.coins - amount.round()
          : currentWallet.coins,
      vouchersCount: currentWallet.vouchersCount,
    );
    try {
      await _persistWallet();
    } catch (_) {
      _walletData = previousWallet;
      rethrow;
    }
    walletNotifier.value++;
  }

  Future<void> _refundWalletForOwner(
    String ownerId,
    String paymentMethod,
    double amount,
  ) async {
    if (paymentMethod != 'Saldoku' && paymentMethod != 'Koin') return;
    final key = _userDataKeyFor(ownerId, 'wallet');
    final defaultWallet = _initialWalletFor(ownerId);
    final savedWallet = await LocalDatabase.instance.readJson(key);
    final current = savedWallet is Map
        ? CustomerWalletInfo(
            balance:
                (savedWallet['balance'] as num?)?.toDouble() ??
                defaultWallet.balance,
            coins:
                (savedWallet['coins'] as num?)?.toInt() ?? defaultWallet.coins,
            vouchersCount:
                (savedWallet['vouchersCount'] as num?)?.toInt() ??
                defaultWallet.vouchersCount,
          )
        : (ownerId == _customerOwnerId ? getWalletInfo() : defaultWallet);

    final updated = CustomerWalletInfo(
      balance: paymentMethod == 'Saldoku'
          ? current.balance + amount
          : current.balance,
      coins: paymentMethod == 'Koin'
          ? current.coins + amount.round()
          : current.coins,
      vouchersCount: current.vouchersCount,
    );

    await LocalDatabase.instance.writeJson(key, {
      'balance': updated.balance,
      'coins': updated.coins,
      'vouchersCount': updated.vouchersCount,
    });

    if (ownerId == _customerOwnerId) {
      _walletData = updated;
      walletNotifier.value++;
    }
  }

  void _validateOrderItems(
    StoreModel store,
    List<({ProductItemModel product, int quantity})> lines,
  ) {
    final latestStore = _stores.firstWhere(
      (s) => s.id == store.id,
      orElse: () => store,
    );
    if (!latestStore.isOpen) {
      throw OrderValidationException(
        'Toko ${latestStore.name} sedang tutup saat ini.',
      );
    }

    for (final line in lines) {
      final latestProduct = _products.firstWhere(
        (p) => p.id == line.product.id,
        orElse: () => line.product,
      );
      if (!latestProduct.isAvailable) {
        throw OrderValidationException(
          'Menu ${latestProduct.name} sedang tidak tersedia.',
        );
      }
      if (!latestProduct.isPreOrder && latestProduct.stock < line.quantity) {
        throw OrderValidationException(
          'Stok ${latestProduct.name} tersisa ${latestProduct.stock}.',
        );
      }
    }
  }

  Future<void> _reserveStockForOrderItems(
    StoreModel store,
    List<({ProductItemModel product, int quantity})> lines,
  ) async {
    var productsChanged = false;
    for (final line in lines) {
      final idx = _products.indexWhere((p) => p.id == line.product.id);
      if (idx == -1) continue;
      final current = _products[idx];
      if (!current.isPreOrder) {
        final nextStock = (current.stock - line.quantity).clamp(0, 999999);
        _products[idx] = current.copyWith(stock: nextStock);
        productsChanged = true;
        await SellerRepository().adjustMenuStockForProduct(
          storeId: store.id,
          productId: current.id,
          delta: -line.quantity,
        );
      }
    }
    if (productsChanged) {
      await _persistProducts();
    }
  }

  Future<void> applyStockDeltaFromSeller({
    required String storeId,
    required String productId,
    required int delta,
  }) async {
    await initialize();
    final idx = _products.indexWhere(
      (p) => p.id == productId && p.storeId == storeId,
    );
    if (idx == -1) return;
    final current = _products[idx];
    if (current.isPreOrder) return;
    final nextStock = (current.stock + delta).clamp(0, 999999);
    _products[idx] = current.copyWith(stock: nextStock);
    await _persistProducts();
  }

  // ────────────────────────── Cart Management ──────────────────────────────

  StoreModel? _cartStore;
  final List<CartItemModel> _cartItems = [];
  final ValueNotifier<int> cartCountNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> ordersNotifier = ValueNotifier<int>(0);

  List<CartItemModel> get cartItems => List.unmodifiable(_cartItems);
  StoreModel? get cartStore => _cartStore;
  int get cartCount => _cartItems.fold(0, (sum, i) => sum + i.quantity);
  double get cartTotal => _cartItems.fold(0, (sum, i) => sum + i.totalPrice);

  bool addToCart(
    StoreModel store,
    ProductItemModel product, {
    int quantity = 1,
    String notes = '',
  }) {
    final latestProduct = _products.firstWhere(
      (p) => p.id == product.id,
      orElse: () => product,
    );
    if (!latestProduct.isAvailable) {
      return false;
    }
    if (_cartStore != null && _cartStore!.id != store.id) {
      // Mengosongkan keranjang jika memesan dari toko lain
      _cartItems.clear();
    }
    _cartStore = store;

    final index = _cartItems.indexWhere((i) => i.product.id == product.id);
    if (index >= 0) {
      _cartItems[index].quantity += quantity;
      if (notes.isNotEmpty) {
        _cartItems[index].notes = notes;
      }
    } else {
      _cartItems.add(
        CartItemModel(product: product, quantity: quantity, notes: notes),
      );
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
    return true;
  }

  void updateCartItemQuantity(String productId, int newQuantity) {
    final index = _cartItems.indexWhere((i) => i.product.id == productId);
    if (index >= 0) {
      if (newQuantity <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index].quantity = newQuantity;
      }
    }
    if (_cartItems.isEmpty) {
      _cartStore = null;
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
  }

  void removeCartItem(String productId) {
    _cartItems.removeWhere((i) => i.product.id == productId);
    if (_cartItems.isEmpty) {
      _cartStore = null;
    }
    cartCountNotifier.value = cartCount;
    unawaited(_persistCart());
  }

  void updateCartItemNotes(String productId, String notes) {
    final index = _cartItems.indexWhere((i) => i.product.id == productId);
    if (index >= 0) {
      _cartItems[index].notes = notes;
      unawaited(_persistCart());
    }
  }

  void clearCart() {
    _cartItems.clear();
    _cartStore = null;
    cartCountNotifier.value = 0;
    unawaited(_persistCart());
  }

  // ────────────────────────── Store & Products ─────────────────────────────

  Future<void> applySellerMenu(MenuModel menu) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final productId = _sellerProductId(menu.id, storeId);
    final index = _products.indexWhere(
      (item) => item.id == productId && item.storeId == storeId,
    );
    final existing = index == -1 ? null : _products[index];
    final product = ProductItemModel(
      id: productId,
      storeId: storeId,
      name: menu.name,
      subtitle: menu.description,
      price: menu.price,
      originalPrice: existing?.originalPrice,
      imagePath: menu.imagePath,
      discountTag: existing?.discountTag,
      isAvailable: menu.isAvailable,
      isPreOrder: menu.isPreOrder,
      stock: menu.stock,
      preOrderEta: menu.preOrderEta,
    );
    if (index == -1) {
      _products.insert(0, product);
    } else {
      _products[index] = product;
    }
    if (!menu.isAvailable) {
      final before = _cartItems.length;
      _cartItems.removeWhere((i) => i.product.id == productId);
      if (_cartItems.length != before) {
        if (_cartItems.isEmpty) {
          _cartStore = null;
        }
        cartCountNotifier.value = cartCount;
        await _persistCart();
      }
    }
    _refreshStoreCatalogSummary(storeId);
    await _persistProducts();
    await _persistStores();
  }

  Future<void> removeSellerMenu(String menuId) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final productId = _sellerProductId(menuId, storeId);
    _products.removeWhere(
      (item) => item.id == productId && item.storeId == storeId,
    );
    _refreshStoreCatalogSummary(storeId);
    await _persistProducts();
    await _persistStores();
  }

  String _sellerProductId(String menuId, String storeId) {
    if (storeId == 's1') {
      return switch (menuId) {
        '1' => 'p1',
        '2' => 'p2',
        '3' => 'p3',
        '4' => 'p4',
        _ => 's1_$menuId',
      };
    }
    if ((storeId == 's2' && menuId == 'p5') ||
        (storeId == 's3' && menuId == 'p6') ||
        (storeId == 's4' && menuId == 'p7')) {
      return menuId;
    }
    return '${storeId}_$menuId';
  }

  void _refreshStoreCatalogSummary(String storeId) {
    final index = _stores.indexWhere((store) => store.id == storeId);
    if (index == -1) return;
    final current = _stores[index];
    final products = _products.where((item) => item.storeId == storeId);
    final availableProducts = products.where((item) => item.isAvailable).toList();
    final activeList = availableProducts.isNotEmpty
        ? availableProducts
        : products.toList();
    final prices = activeList.map((item) => item.price).toList();
    final minimumPrice = prices.isEmpty
        ? null
        : prices.reduce((a, b) => a < b ? a : b);
    _stores[index] = StoreModel(
      id: current.id,
      sellerId: current.sellerId,
      name: current.name,
      subtitle: current.subtitle,
      address: current.address,
      rating: current.rating,
      reviewsCount: current.reviewsCount,
      startingPrice: minimumPrice == null
          ? 'Belum ada menu'
          : '${(minimumPrice / 1000).round()}rb',
      distanceKm: current.distanceKm,
      deliveryTimeMinutes: current.deliveryTimeMinutes,
      imagePath: current.imagePath,
      tags: current.tags,
      operatingHours: current.operatingHours,
      isOpen: current.isOpen,
      priceRange: prices.isEmpty
          ? current.priceRange
          : '${(prices.reduce((a, b) => a < b ? a : b) / 1000).round()}-${(prices.reduce((a, b) => a > b ? a : b) / 1000).round()}rb',
      menuVariations: availableProducts.length,
    );
  }

  Future<void> registerStoreForCurrentSeller(StoreProfileData profile) async {
    await initialize();
    final seller = AuthRepository().currentUser;
    if (seller == null || seller.role != 'seller') return;
    final storeId = SellerRepository().currentStoreId;
    final existingIndex = _stores.indexWhere((store) => store.id == storeId);
    final store = StoreModel(
      id: storeId,
      sellerId: seller.id,
      name: profile.name,
      subtitle: profile.description.isEmpty
          ? profile.category
          : profile.description,
      address: profile.address,
      rating: 0,
      reviewsCount: 0,
      startingPrice: 'Belum ada menu',
      distanceKm: 0,
      deliveryTimeMinutes: 20,
      imagePath: 'assets/images/resto_banner.png',
      tags: const ['Toko baru'],
      operatingHours: profile.operatingHours.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(' • '),
      isOpen: profile.isOpen,
      priceRange: 'Belum tersedia',
      menuVariations: 0,
    );
    if (existingIndex == -1) {
      _stores.insert(0, store);
    } else {
      _stores[existingIndex] = store;
    }
    await _persistStores();
  }

  Future<void> updatePrimaryStoreProfile(StoreProfileData profile) async {
    await initialize();
    final storeId = SellerRepository().currentStoreId;
    final index = _stores.indexWhere((store) => store.id == storeId);
    if (index == -1) return;
    final current = _stores[index];
    _stores[index] = StoreModel(
      id: current.id,
      sellerId: current.sellerId,
      name: profile.name,
      subtitle: profile.description.isEmpty
          ? profile.category
          : profile.description,
      address: profile.address,
      rating: current.rating,
      reviewsCount: current.reviewsCount,
      startingPrice: current.startingPrice,
      distanceKm: current.distanceKm,
      deliveryTimeMinutes: current.deliveryTimeMinutes,
      imagePath: current.imagePath,
      tags: current.tags,
      operatingHours: profile.operatingHours.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join(' • '),
      isOpen: profile.isOpen,
      priceRange: current.priceRange,
      menuVariations: current.menuVariations,
    );
    await _persistStores();
  }

  Future<List<StoreModel>> getNearbyStores({
    String filter = 'Semua',
    String query = '',
  }) async {
    await initialize();
    final q = query.trim().toLowerCase();
    Iterable<StoreModel> result = _stores.where((store) => store.isOpen);

    if (q.isNotEmpty) {
      result = result.where((store) {
        final storeMatch =
            store.name.toLowerCase().contains(q) ||
            store.subtitle.toLowerCase().contains(q) ||
            store.address.toLowerCase().contains(q);
        if (storeMatch) return true;
        return _products.any(
          (p) =>
              p.storeId == store.id &&
              p.isAvailable &&
              (p.name.toLowerCase().contains(q) ||
                  p.subtitle.toLowerCase().contains(q)),
        );
      });
    }

    if (filter == 'Diskon') {
      result = result.where(
        (store) =>
            store.tags.any((t) => t.toLowerCase().contains('diskon')),
      );
    } else if (filter == 'Bintang 4+') {
      result = result.where((store) => store.rating >= 4.0);
    }

    final list = result.toList();
    if (filter == 'Terdekat') {
      list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    } else if (filter == 'Populer' || filter == 'Bintang 4+') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  bool hasReviewedOrder(String orderId) => _reviews.containsKey(orderId);

  Future<bool> submitOrderReview({
    required CustomerOrderModel order,
    required int rating,
    required String comment,
  }) async {
    await initialize();
    if (rating < 1 || rating > 5 || hasReviewedOrder(order.orderId)) {
      return false;
    }

    final storeId = order.store?.id ??
        _stores
            .firstWhere(
              (s) => s.name == order.storeName,
              orElse: () => _stores.first,
            )
            .id;

    _reviews[order.orderId] = {
      'orderId': order.orderId,
      'storeId': storeId,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };

    final storeIdx = _stores.indexWhere((s) => s.id == storeId);
    if (storeIdx != -1) {
      final current = _stores[storeIdx];
      final nextCount = current.reviewsCount + 1;
      final nextRating =
          ((current.rating * current.reviewsCount) + rating) / nextCount;
      _stores[storeIdx] = StoreModel(
        id: current.id,
        sellerId: current.sellerId,
        name: current.name,
        subtitle: current.subtitle,
        address: current.address,
        rating: double.parse(nextRating.toStringAsFixed(1)),
        reviewsCount: nextCount,
        startingPrice: current.startingPrice,
        distanceKm: current.distanceKm,
        deliveryTimeMinutes: current.deliveryTimeMinutes,
        imagePath: current.imagePath,
        tags: current.tags,
        operatingHours: current.operatingHours,
        isOpen: current.isOpen,
        priceRange: current.priceRange,
        menuVariations: current.menuVariations,
      );
      await _persistStores();
    }

    await LocalDatabase.instance.writeJson('customer.reviews', _reviews);
    ordersNotifier.value++;
    return true;
  }

  Future<StoreModel?> getStoreById(String id) async {
    await initialize();
    try {
      return _stores.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<StoreModel?> getDefaultStore() async {
    await initialize();
    for (final store in _stores) {
      if (store.isOpen) return store;
    }
    return null;
  }

  Future<bool> hasStore(String id) async {
    await initialize();
    return _stores.any((store) => store.id == id);
  }

  Future<List<ProductItemModel>> getPopularProducts() async {
    await initialize();
    final openStoreIds = _stores
        .where((store) => store.isOpen)
        .map((store) => store.id)
        .toSet();
    return _products
        .where(
          (product) =>
              product.isAvailable && openStoreIds.contains(product.storeId),
        )
        .toList();
  }

  Future<List<ProductItemModel>> getSuggestedProducts({
    String? storeId,
    int limit = 2,
  }) async {
    await initialize();
    final cartProductIds = _cartItems.map((item) => item.product.id).toSet();
    final openStoreIds = _stores
        .where((store) => store.isOpen)
        .map((store) => store.id)
        .toSet();
    return _products
        .where(
          (product) =>
              product.isAvailable &&
              openStoreIds.contains(product.storeId) &&
              (storeId == null || product.storeId == storeId) &&
              !cartProductIds.contains(product.id),
        )
        .take(limit)
        .toList();
  }

  Future<List<ProductItemModel>> getProductsForStore(
    String storeId, {
    bool includeUnavailable = false,
  }) async {
    await initialize();
    return _products
        .where(
          (product) =>
              product.storeId == storeId &&
              (includeUnavailable || product.isAvailable),
        )
        .toList();
  }

  // ────────────────────────── Orders & History ─────────────────────────────

  Future<List<CustomerOrderModel>> getActiveOrders() async {
    await initialize();
    await _refreshOrderStatusesFromSellers();
    return List.from(_activeOrders);
  }

  Future<List<CustomerOrderModel>> getHistoryOrders() async {
    await initialize();
    await _refreshOrderStatusesFromSellers();
    return List.from(_historyOrders);
  }

  Future<void> _refreshOrderStatusesFromSellers() async {
    final pendingOrders = [..._activeOrders, ..._historyOrders];
    if (pendingOrders.isEmpty) return;

    final database = LocalDatabase.instance;
    final ordersBySeller = <String, List<dynamic>>{};
    for (final order in pendingOrders) {
      final store = order.store;
      final sellerId =
          _sellerIdForStoreId(store?.id ?? '') ?? store?.sellerId;
      if (sellerId == null || sellerId.isEmpty) continue;

      final sellerOrders = ordersBySeller.putIfAbsent(sellerId, () => []);
      if (sellerOrders.isEmpty) {
        final key = sellerId == 'seller_001'
            ? 'seller.orders'
            : 'seller.user.$sellerId.orders';
        final savedOrders = await database.readJson(key);
        if (savedOrders is List) sellerOrders.addAll(savedOrders);
      }

      for (final entry in sellerOrders) {
        if (entry is! Map || entry['orderId']?.toString() != order.orderId) {
          continue;
        }
        final sellerStatus = entry['status']?.toString();
        if (sellerStatus == null || sellerStatus == 'Baru') continue;
        final mapped = _customerStatusForSellerStatus(
          sellerStatus,
          orderId: order.orderId,
        );
        if (mapped != order.status) {
          await syncOrderStatusFromSeller(order.orderId, sellerStatus);
        }
        break;
      }
    }
  }

  String? _sellerIdForStoreId(String storeId) => switch (storeId) {
    's1' => 'seller_001',
    's2' => 'seller_lauk',
    's3' => 'seller_iwak',
    's4' => 'seller_mamang',
    _ when storeId.startsWith('store_') => storeId.substring('store_'.length),
    _ => null,
  };

  String _customerStatusForSellerStatus(
    String sellerStatus, {
    String? orderId,
  }) {
    if (sellerStatus == 'Siap Diambil') {
      final delivery = orderId == null
          ? null
          : DriverRepository().getDeliveryByOrderIdSync(orderId);
      return switch (delivery?.status) {
        'Sedang Diantar' => 'Sedang Diantar',
        'Menuju Toko' => 'Kurir Menuju Toko',
        'Selesai' => 'SELESAI',
        _ => 'Menunggu Kurir',
      };
    }
    return switch (sellerStatus) {
      'Ditolak' => 'Dibatalkan',
      'Selesai' => 'SELESAI',
      'Menunggu Kurir' => 'Menunggu Kurir',
      'Kurir Menuju Toko' => 'Kurir Menuju Toko',
      'Sedang Diantar' => 'Sedang Diantar',
      _ => sellerStatus,
    };
  }

  Future<CustomerOrderModel> createOrder({
    required StoreModel store,
    required ProductItemModel item,
    required int quantity,
    required String address,
    required String paymentMethod,
    double deliveryFee = 0,
  }) async {
    await activateForCurrentUser();
    final lines = [(product: item, quantity: quantity)];
    _validateOrderItems(store, lines);
    final totalPrice = (item.price * quantity) + deliveryFee;
    await _chargeWallet(paymentMethod, totalPrice);

    try {
      await Future.delayed(const Duration(milliseconds: 200));
      final now = DateTime.now();
      final timeStr =
          'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • ${item.isPreOrder ? "Pre-Order" : "Pengantaran"}';

      final cartItem = CartItemModel(product: item, quantity: quantity);

      final orderId =
          '${item.isPreOrder ? "PO" : "MR"}-${DateTime.now().microsecondsSinceEpoch}';
      final newOrder = CustomerOrderModel(
        orderId: orderId,
        storeName: store.name,
        items: '${quantity}x ${item.name}${item.isPreOrder ? " (PO)" : ""}',
        totalPrice: totalPrice,
        status: item.isPreOrder ? 'Pre-Order' : 'Baru',
        orderTime: timeStr,
        storeImagePath: store.imagePath,
        estimatedMinutes: item.isPreOrder ? store.deliveryTimeMinutes : 2,
        isPreOrder: item.isPreOrder,
        orderItems: [cartItem],
        store: store,
        deliveryAddress: address,
        paymentMethod: paymentMethod,
        deliveryFee: deliveryFee,
      );
      _activeOrders.insert(0, newOrder);
      await _persistActiveOrders();
      ordersNotifier.value++;

      // Teruskan pesanan ke Mitra (Seller)
      final currentUser = AuthRepository().currentUser;
      final customerName = currentUser?.name ?? 'Pelanggan MariRasa';
      final sellerOrder = OrderModel(
        orderId: orderId,
        storeId: store.id,
        customerId: currentUser?.id,
        customerName: customerName,
        customerPhone: currentUser?.phone ?? '',
        orderTime:
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
        orderType: item.isPreOrder ? 'Pre-Order' : 'Ojek Online',
        items: [
          OrderItem(
            name: '${item.name}${item.isPreOrder ? " (PO)" : ""}',
            qty: quantity,
            size: '1 box',
          ),
        ],
        totalPrice: totalPrice,
        deliveryFee: deliveryFee,
        status: 'Baru',
        isPreOrder: item.isPreOrder,
        deliveryAddress: address,
        paymentMethod: paymentMethod,
      );
      await _reserveStockForOrderItems(store, lines);
      await SellerRepository().addIncomingOrder(
        sellerOrder,
        storeId: store.id,
      );

      return newOrder;
    } catch (_) {
      await _refundWalletForOwner(_customerOwnerId, paymentMethod, totalPrice);
      rethrow;
    }
  }

  Future<CustomerOrderModel> createOrderFromCart({
    required String address,
    required String paymentMethod,
    double deliveryFee = 0,
  }) async {
    await activateForCurrentUser();
    await Future.delayed(const Duration(milliseconds: 200));
    if (_cartItems.isEmpty) {
      throw StateError('Keranjang belanja kosong');
    }
    final store = _cartStore ?? _stores.first;
    final lines = _cartItems
        .map((ci) => (product: ci.product, quantity: ci.quantity))
        .toList();
    _validateOrderItems(store, lines);
    final totalDue = cartTotal + deliveryFee;
    await _chargeWallet(paymentMethod, totalDue);

    final readyCartItems = _cartItems
        .where((i) => !i.product.isPreOrder)
        .toList();
    final poCartItems = _cartItems.where((i) => i.product.isPreOrder).toList();

    final now = DateTime.now();
    final currentUser = AuthRepository().currentUser;
    final customerName = currentUser?.name ?? 'Pelanggan MariRasa';
    final timestamp = DateTime.now().microsecondsSinceEpoch.toString();

    CustomerOrderModel? primaryOrder;

    try {
      // 1. Pesanan Ready: Langsung diproses hari ini tanpa menunggu PO
      if (readyCartItems.isNotEmpty) {
        final readySummary = readyCartItems
            .map((i) => '${i.quantity}x ${i.product.name}')
            .join(', ');
        final readySubtotal = readyCartItems.fold<double>(
          0,
          (sum, i) => sum + i.totalPrice,
        );
        final readyTotal = readySubtotal + deliveryFee;
        final readyOrderId = 'MR-$timestamp';
        final readyTimeStr =
            'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • Pengantaran';

        final readyOrder = CustomerOrderModel(
          orderId: readyOrderId,
          storeName: store.name,
          items: readySummary,
          totalPrice: readyTotal,
          status: 'Baru',
          orderTime: readyTimeStr,
          storeImagePath: store.imagePath,
          estimatedMinutes: 2,
          isPreOrder: false,
          orderItems: List.from(readyCartItems),
          store: store,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
          deliveryFee: deliveryFee,
        );

        _activeOrders.insert(0, readyOrder);
        primaryOrder = readyOrder;

        // Teruskan pesanan ready ke Akun Mitra
        final sellerReadyOrder = OrderModel(
          orderId: readyOrderId,
          storeId: store.id,
          customerId: currentUser?.id,
          customerName: customerName,
          customerPhone: currentUser?.phone ?? '',
          orderTime:
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
          orderType: 'Ojek Online',
          items: readyCartItems
              .map(
                (ci) => OrderItem(
                  name: ci.product.name,
                  qty: ci.quantity,
                  size: ci.notes.isNotEmpty ? '(${ci.notes})' : '1 box',
                ),
              )
              .toList(),
          totalPrice: readyTotal,
          deliveryFee: deliveryFee,
          status: 'Baru',
          isPreOrder: false,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
        );
        await SellerRepository().addIncomingOrder(
          sellerReadyOrder,
          storeId: store.id,
        );
      }

      // 2. Pesanan Pre-Order: Diproses terpisah sesuai jadwal PO (tidak menahan pesanan ready)
      if (poCartItems.isNotEmpty) {
        final poSummary = poCartItems
            .map((i) => '${i.quantity}x ${i.product.name} (PO)')
            .join(', ');
        final poSubtotal = poCartItems.fold<double>(
          0,
          (sum, i) => sum + i.totalPrice,
        );
        final poDeliveryFee = readyCartItems.isEmpty ? deliveryFee : 0.0;
        final poTotal = poSubtotal + poDeliveryFee;
        final poOrderId = 'PO-$timestamp';
        final poTimeStr =
            'Hari Ini, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} • Pre-Order';

        final poOrder = CustomerOrderModel(
          orderId: poOrderId,
          storeName: store.name,
          items: poSummary,
          totalPrice: poTotal,
          status: 'Pre-Order',
          orderTime: poTimeStr,
          storeImagePath: store.imagePath,
          estimatedMinutes: store.deliveryTimeMinutes,
          isPreOrder: true,
          orderItems: List.from(poCartItems),
          store: store,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
          deliveryFee: poDeliveryFee,
        );

        _activeOrders.insert(0, poOrder);
        primaryOrder ??= poOrder;

        // Teruskan pesanan pre-order ke Akun Mitra
        final sellerPoOrder = OrderModel(
          orderId: poOrderId,
          storeId: store.id,
          customerId: currentUser?.id,
          customerName: customerName,
          customerPhone: currentUser?.phone ?? '',
          orderTime:
              '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
          orderType: 'Pre-Order',
          items: poCartItems
              .map(
                (ci) => OrderItem(
                  name: '${ci.product.name} (PO)',
                  qty: ci.quantity,
                  size: ci.notes.isNotEmpty ? '(${ci.notes})' : '1 box',
                ),
              )
              .toList(),
          totalPrice: poTotal,
          deliveryFee: poDeliveryFee,
          status: 'Baru',
          isPreOrder: true,
          deliveryAddress: address,
          paymentMethod: paymentMethod,
        );
        await SellerRepository().addIncomingOrder(
          sellerPoOrder,
          storeId: store.id,
        );
      }

      await _reserveStockForOrderItems(store, lines);
      ordersNotifier.value++;
      await _persistActiveOrders();
      clearCart();

      return primaryOrder!;
    } catch (_) {
      await _refundWalletForOwner(_customerOwnerId, paymentMethod, totalDue);
      rethrow;
    }
  }

  Future<void> completeOrder(String orderId) async {
    await initialize();
    await Future.delayed(const Duration(milliseconds: 100));
    final index = _activeOrders.indexWhere((o) => o.orderId == orderId);
    if (index >= 0) {
      final order = _activeOrders.removeAt(index);
      final completed = order.copyWith(status: 'SELESAI', isCompleted: true);
      _historyOrders.insert(0, completed);
      await _persistActiveOrders();
      await _persistHistoryOrders();
      ordersNotifier.value++;
      // Sinkronisasi status selesai ke Mitra
      await SellerRepository().syncOrderStatusFromCustomer(orderId, 'Selesai');
    }
  }

  Future<void> syncOrderStatusFromSeller(
    String orderId,
    String sellerStatus,
  ) async {
    await initialize();
    final database = LocalDatabase.instance;
    final ownerIds = <String>{_customerOwnerId, 'guest'};
    final accounts = await database.readJson('auth.accounts');
    if (accounts is List) {
      for (final account in accounts) {
        if (account is Map) {
          final ownerId = account['id']?.toString();
          if (ownerId != null && ownerId.isNotEmpty) ownerIds.add(ownerId);
        }
      }
    }

    var currentOwnerChanged = false;
    final mappedStatus = _customerStatusForSellerStatus(
      sellerStatus,
      orderId: orderId,
    );
    final isFinalCompleted = mappedStatus == 'SELESAI';
    final isCancelled = sellerStatus == 'Ditolak' || mappedStatus == 'Dibatalkan';
    final isArchived = isFinalCompleted || isCancelled;

    for (final ownerId in ownerIds) {
      final activeKey = _userDataKeyFor(ownerId, 'active_orders');
      final historyKey = _userDataKeyFor(ownerId, 'history_orders');
      final activeData = await database.readJson(activeKey);
      final historyData = await database.readJson(historyKey);
      if (activeData is! List && historyData is! List) continue;

      final active = activeData is List
          ? _decodeCustomerOrders(activeData)
          : <CustomerOrderModel>[];
      final history = historyData is List
          ? _decodeCustomerOrders(historyData)
          : <CustomerOrderModel>[];
      final activeIndex = active.indexWhere((o) => o.orderId == orderId);
      var changed = false;

      if (activeIndex != -1) {
        final order = active[activeIndex];
        if (isArchived) {
          active.removeAt(activeIndex);
          final archived = order.copyWith(
            status: isCancelled ? 'Dibatalkan' : 'SELESAI',
            isCompleted: isFinalCompleted,
          );
          final historyIndex = history.indexWhere((o) => o.orderId == orderId);
          if (historyIndex == -1) {
            history.insert(0, archived);
          } else {
            history[historyIndex] = archived;
          }
          if (isCancelled) {
            await _refundWalletForOwner(
              ownerId,
              order.paymentMethod,
              order.totalPrice,
            );
          }
        } else {
          active[activeIndex] = order.copyWith(status: mappedStatus);
        }
        changed = true;
      } else if (isFinalCompleted) {
        final historyIndex = history.indexWhere((o) => o.orderId == orderId);
        if (historyIndex != -1 && !history[historyIndex].isCompleted) {
          history[historyIndex] = history[historyIndex].copyWith(
            status: 'SELESAI',
            isCompleted: true,
          );
          changed = true;
        }
      }

      if (!changed) continue;
      await database.writeJson(
        activeKey,
        active.map(ModelCodec.customerOrderToJson).toList(),
      );
      if (isArchived) {
        await database.writeJson(
          historyKey,
          history.map(ModelCodec.customerOrderToJson).toList(),
        );
      }

      if (ownerId == _customerOwnerId) {
        _activeOrders = active;
        _historyOrders = history;
        currentOwnerChanged = true;
      }
    }

    if (currentOwnerChanged) {
      ordersNotifier.value++;
    }
  }

  String _userDataKeyFor(String ownerId, String name) =>
      'customer.user.$ownerId.$name';

  Future<void> reorder(CustomerOrderModel order) async {
    await initialize();
    await Future.delayed(const Duration(milliseconds: 100));
    final store =
        order.store ??
        (_stores.any((s) => s.name == order.storeName)
            ? _stores.firstWhere((s) => s.name == order.storeName)
            : _stores.first);

    clearCart();
    if (order.orderItems.isNotEmpty) {
      for (final item in order.orderItems) {
        addToCart(
          store,
          item.product,
          quantity: item.quantity,
          notes: item.notes,
        );
      }
    } else {
      addToCart(store, mockCustomerProducts.first, quantity: 1);
    }
  }

  Future<List<CustomerChatModel>> getChats() async {
    await activateForCurrentUser();
    return List.from(_chats);
  }

  Future<void> addCourierChatMessage({
    required String sender,
    required String message,
    String? targetCustomerId,
    String? orderId,
    String? driverId,
  }) async {
    await initialize();
    final targetOwnerId = await _resolveTargetCustomerOwnerId(
      targetCustomerId: targetCustomerId,
      orderId: orderId,
    );
    final newChat = CustomerChatModel(
      id: 'chat_${DateTime.now().microsecondsSinceEpoch}',
      sender: sender,
      message: message,
      time: 'Baru saja',
      avatarPath: 'assets/images/ahmad_kurir.png',
      isRead: false,
      isCourier: true,
      orderId: orderId,
      driverId: driverId,
    );

    if (targetOwnerId == _customerOwnerId) {
      _chats.insert(0, newChat);
      await _persistChats();
      chatsNotifier.value++;
      return;
    }

    final key = _userDataKeyFor(targetOwnerId, 'chats');
    final saved = await LocalDatabase.instance.readJson(key);
    final chats = saved is List
        ? saved
              .map(
                (entry) => ModelCodec.chatFromJson(
                  Map<String, dynamic>.from(entry as Map),
                ),
              )
              .toList()
        : List<CustomerChatModel>.from(mockCustomerChats);
    chats.insert(0, newChat);
    await LocalDatabase.instance.writeJson(
      key,
      chats.map(ModelCodec.chatToJson).toList(),
    );
  }

  Future<String> _resolveTargetCustomerOwnerId({
    String? targetCustomerId,
    String? orderId,
  }) async {
    if (targetCustomerId != null && targetCustomerId.isNotEmpty) {
      return targetCustomerId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      final database = LocalDatabase.instance;
      final ownerIds = <String>{'usr_001', 'guest', _customerOwnerId};
      final accounts = await database.readJson('auth.accounts');
      if (accounts is List) {
        for (final account in accounts) {
          if (account is Map) {
            final id = account['id']?.toString();
            if (id != null && id.isNotEmpty) ownerIds.add(id);
          }
        }
      }
      for (final ownerId in ownerIds) {
        for (final bucket in const ['active_orders', 'history_orders']) {
          final data = await database.readJson(_userDataKeyFor(ownerId, bucket));
          if (data is! List) continue;
          final found = data.any(
            (entry) => entry is Map && entry['orderId']?.toString() == orderId,
          );
          if (found) return ownerId;
        }
      }
    }
    return _customerOwnerId;
  }

  Future<void> markChatRead(String chatId) async {
    await initialize();
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx == -1 || _chats[idx].isRead) return;
    final current = _chats[idx];
    _chats[idx] = CustomerChatModel(
      id: current.id,
      sender: current.sender,
      message: current.message,
      time: current.time,
      avatarPath: current.avatarPath,
      isRead: true,
      isMerchant: current.isMerchant,
      isCourier: current.isCourier,
      isPromo: current.isPromo,
      orderId: current.orderId,
      driverId: current.driverId,
    );
    await _persistChats();
    chatsNotifier.value++;
  }

  Future<void> addCustomerReply({
    required String recipientName,
    required String message,
    bool isCourier = false,
    bool isMerchant = false,
    String? orderId,
    String? driverId,
  }) async {
    await activateForCurrentUser();
    final text = message.trim();
    if (text.isEmpty || !isCourier) return;
    _chats.insert(
      0,
      CustomerChatModel(
        id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
        sender: recipientName,
        message: 'Anda: $text',
        time: 'Baru saja',
        avatarPath: 'assets/images/ahmad_kurir.png',
        isRead: true,
        isCourier: true,
        orderId: orderId,
        driverId: driverId,
      ),
    );
    await _persistChats();
    chatsNotifier.value++;
    final user = AuthRepository().currentUser;
    await DriverRepository().addCustomerReplyForCourier(
      customerName: user?.name ?? 'Pelanggan',
      customerId: user?.id,
      message: text,
      orderId: orderId,
      driverId: driverId,
    );
  }
}
