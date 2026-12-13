import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_marirasa/data/auth_repository.dart';
import 'package:ui_marirasa/data/customer_repository.dart';
import 'package:ui_marirasa/data/driver_repository.dart';
import 'package:ui_marirasa/data/local_database.dart';
import 'package:ui_marirasa/data/local_database_backend.dart';
import 'package:ui_marirasa/data/seller_repository.dart';
import 'package:ui_marirasa/main.dart';
import 'package:ui_marirasa/models/customer_models.dart';
import 'package:ui_marirasa/presenters/seller/update_menu_presenter.dart';
import 'package:ui_marirasa/screens/auth/driver_login_screen.dart';
import 'package:ui_marirasa/screens/auth/driver_register_screen.dart';
import 'package:ui_marirasa/screens/auth/login_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_delivery_detail_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_main_screen.dart';
import 'package:ui_marirasa/screens/driver/driver_orders_screen.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class _MemoryLocalDatabaseBackend implements LocalDatabaseBackend {
  final Map<String, String> _storage = {};

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> read(String key) async => _storage[key];

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }
}

void main() {
  setUp(() async {
    LocalDatabase.instance.setBackendForTesting(_MemoryLocalDatabaseBackend());
    AuthRepository().resetForTesting();
    CustomerRepository().resetForTesting();
    SellerRepository().resetForTesting();
    DriverRepository().resetForTesting();

    await LocalDatabase.instance.initialize();
    await AuthRepository().initialize();
    await CustomerRepository().initialize();
    await SellerRepository().initialize();
    await DriverRepository().initialize();
  });

  group('DriverRepository & Auth', () {
    test('demo driver login succeeds and loads Ahmad Kurir profile', () async {
      final ok = await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      expect(ok, isTrue);

      await DriverRepository().activateForCurrentDriver();
      final profile = DriverRepository().getDriverProfile();
      expect(profile.name, 'Ahmad Kurir');
      expect(profile.plateNumber, 'DA 4892 BB');
    });

    test(
      'existing customer can register as driver and switch roles',
      () async {
        final loggedIn = await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        expect(loggedIn, isTrue);

        final registered = await AuthRepository().registerDriver(
          fullName: 'Andi Ulin',
          email: 'demo@email.com',
          phone: '081234567890',
          vehicleType: 'Motor',
          vehicleName: 'Yamaha NMAX',
          plateNumber: 'DA 1234 XY',
          password: 'password123',
        );
        expect(registered, isTrue);

        final user = AuthRepository().currentUser!;
        expect(user.role, 'driver');
        expect(user.canUseRole('customer'), isTrue);
        expect(user.canUseRole('driver'), isTrue);

        final switchedBack = await AuthRepository().switchRole('customer');
        expect(switchedBack, isTrue);
        expect(AuthRepository().currentUser!.role, 'customer');
      },
    );

    test(
      'end-to-end 3-way sync: customer -> seller -> driver -> complete',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final order = await CustomerRepository().createOrder(
          store: store,
          item: ProductItemModel(
            id: 'p1',
            storeId: 's1',
            name: 'Ayam Ketumbar 1 box',
            subtitle: 'Ayam marinasi',
            price: 35000,
            imagePath: 'assets/images/ayam_ketumbar.png',
          ),
          quantity: 1,
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'Saldoku',
          deliveryFee: 8000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        await SellerRepository().updateOrderStatus(order.orderId, 'Diproses');
        await SellerRepository().updateOrderStatus(
          order.orderId,
          'Siap Diambil',
        );

        final available = await DriverRepository().getAvailableDeliveries();
        expect(available.any((d) => d.orderId == order.orderId), isTrue);

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await DriverRepository().toggleOnlineStatus(false);
        expect(await DriverRepository().acceptDelivery(order.orderId), isFalse);

        await DriverRepository().toggleOnlineStatus(true);
        final summaryBefore = await DriverRepository().getDashboardSummary();
        final initialCompletedCount =
            summaryBefore.profile.completedDeliveries;

        expect(await DriverRepository().acceptDelivery(order.orderId), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId(
            order.orderId,
          ))?.status,
          'Menuju Toko',
        );

        expect(await DriverRepository().markPickedUp(order.orderId), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId(
            order.orderId,
          ))?.status,
          'Sedang Diantar',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final activeCustomerOrders = await CustomerRepository()
            .getActiveOrders();
        expect(
          activeCustomerOrders
              .firstWhere((o) => o.orderId == order.orderId)
              .status,
          'Sedang Diantar',
        );

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        expect(
          await DriverRepository().completeDelivery(
            order.orderId,
            deliveryNote: 'Diserahkan ke penerima',
          ),
          isTrue,
        );

        final summaryAfter = await DriverRepository().getDashboardSummary();
        expect(
          summaryAfter.profile.completedDeliveries,
          initialCompletedCount + 1,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final sellerCompleted = await SellerRepository().getOrdersByStatus(
          'Selesai',
        );
        expect(sellerCompleted.any((o) => o.orderId == order.orderId), isTrue);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final customerHistory = await CustomerRepository().getHistoryOrders();
        expect(
          customerHistory.any(
            (o) => o.orderId == order.orderId && o.status == 'SELESAI',
          ),
          isTrue,
        );
      },
    );

    test(
      'driver balance withdrawal validates balance and records transaction',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        final before = await DriverRepository().getEarningsReport('Hari Ini');
        expect(before.walletBalance, 68000);

        final tooMuch = await DriverRepository().withdrawBalance(
          amount: 100000,
          destination: 'BCA (12345)',
        );
        expect(tooMuch, isFalse);

        final ok = await DriverRepository().withdrawBalance(
          amount: 20000,
          destination: 'BCA (12345)',
        );
        expect(ok, isTrue);

        final after = await DriverRepository().getEarningsReport('Hari Ini');
        expect(after.walletBalance, 48000);
        expect(after.transactions.first.isWithdrawal, isTrue);
        expect(after.transactions.first.amount, -20000);
      },
    );

    test(
      'courier quick chat routes to ordering customer inbox and order preserves phone & fee',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);
        final order = await CustomerRepository().createOrder(
          store: store,
          item: product,
          quantity: 1,
          address: 'Jl. Unlam III No. 11 (Catatan: Titip pos satpam)',
          paymentMethod: 'Saldoku',
          deliveryFee: 10000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().updateOrderStatus(order.orderId, 'Diproses');
        await SellerRepository().updateOrderStatus(
          order.orderId,
          'Siap Diambil',
        );

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        final delivery = await DriverRepository().getDeliveryByOrderId(
          order.orderId,
        );
        expect(delivery, isNotNull);
        expect(delivery!.customerId, 'usr_001');
        expect(delivery.customerPhone, '081234567890');
        expect(delivery.deliveryFee, 10000);
        expect(delivery.customerAddress, contains('Titip pos satpam'));

        await DriverRepository().sendQuickMessageToCustomer(
          orderId: order.orderId,
          message: 'Saya sudah di depan pagar kak',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final chats = await CustomerRepository().getChats();
        expect(
          chats.any(
            (c) =>
                c.isCourier &&
                !c.isRead &&
                c.message == 'Saya sudah di depan pagar kak',
          ),
          isTrue,
        );
      },
    );

    test(
      'rejecting Saldoku and Koin orders refunds wallet, archives order, and restores stock',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final initialWallet = CustomerRepository().getWalletInfo();
        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);
        final initialStock = product.stock;

        final saldokuOrder = await CustomerRepository().createOrder(
          store: store,
          item: product,
          quantity: 2,
          address: 'Jl. Merdeka',
          paymentMethod: 'Saldoku',
          deliveryFee: 0,
        );

        expect(
          CustomerRepository().getWalletInfo().balance,
          initialWallet.balance - (product.price * 2),
        );
        final afterSaldokuProduct =
            (await CustomerRepository().getProductsForStore('s1'))
                .firstWhere((p) => p.id == product.id);
        expect(afterSaldokuProduct.stock, initialStock - 2);

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().rejectOrder(saldokuOrder.orderId);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(
          CustomerRepository().getWalletInfo().balance,
          initialWallet.balance,
        );
        final restoredProduct =
            (await CustomerRepository().getProductsForStore('s1'))
                .firstWhere((p) => p.id == product.id);
        expect(restoredProduct.stock, initialStock);
        final history = await CustomerRepository().getHistoryOrders();
        expect(
          history.any(
            (o) => o.orderId == saldokuOrder.orderId && o.status == 'Dibatalkan',
          ),
          isTrue,
        );

        // Koin payment + refund
        final affordableItem = ProductItemModel(
          id: 'p_coin_test',
          storeId: 's1',
          name: 'Ayam Ketumbar 1 box',
          subtitle: 'Test Koin',
          price: 1000,
          imagePath: 'assets/images/ayam_ketumbar.png',
          stock: 5,
        );
        final koinOrder = await CustomerRepository().createOrder(
          store: store,
          item: affordableItem,
          quantity: 2,
          address: 'Jl. Merdeka',
          paymentMethod: 'Koin',
          deliveryFee: 0,
        );
        expect(
          CustomerRepository().getWalletInfo().coins,
          initialWallet.coins - 2000,
        );

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        await SellerRepository().rejectOrder(koinOrder.orderId);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(CustomerRepository().getWalletInfo().coins, initialWallet.coins);
      },
    );

    test(
      'checkout validation blocks closed store, unavailable menu, and insufficient stock',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store = (await CustomerRepository().getStoreById('s1'))!;
        final product = (await CustomerRepository().getProductsForStore('s1'))
            .firstWhere((p) => !p.isPreOrder);

        expect(
          () => CustomerRepository().createOrder(
            store: store,
            item: product,
            quantity: product.stock + 5,
            address: 'Jl. Merdeka',
            paymentMethod: 'COD',
          ),
          throwsA(isA<OrderValidationException>()),
        );

        // Close store as seller
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final profile = SellerRepository().getStoreProfile();
        profile.isOpen = false;
        await SellerRepository().updateStoreProfile(profile);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        expect(
          () => CustomerRepository().createOrder(
            store: store,
            item: product,
            quantity: 1,
            address: 'Jl. Merdeka',
            paymentMethod: 'COD',
          ),
          throwsA(isA<OrderValidationException>()),
        );
      },
    );

    test(
      'driver releaseDelivery returns order to Menunggu Kurir and mock MR-908301 syncs all 3 roles',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        expect(await DriverRepository().acceptDelivery('MR-908301'), isTrue);
        expect(
          (await DriverRepository().getDeliveryByOrderId('MR-908301'))?.status,
          'Menuju Toko',
        );

        expect(await DriverRepository().releaseDelivery('MR-908301'), isTrue);
        final released = await DriverRepository().getDeliveryByOrderId(
          'MR-908301',
        );
        expect(released?.status, 'Menunggu Kurir');
        expect(released?.assignedDriverId, isNull);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final custOrders = await CustomerRepository().getActiveOrders();
        expect(
          custOrders.firstWhere((o) => o.orderId == 'MR-908301').status,
          'Menunggu Kurir',
        );

        // Now complete MR-908301 end-to-end across driver -> seller_lauk -> usr_001
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        expect(await DriverRepository().acceptDelivery('MR-908301'), isTrue);
        expect(await DriverRepository().markPickedUp('MR-908301'), isTrue);
        expect(await DriverRepository().completeDelivery('MR-908301'), isTrue);

        await AuthRepository().loginSeller(
          email: 'seller.lauk@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();
        final laukCompleted = await SellerRepository().getOrdersByStatus(
          'Selesai',
        );
        expect(laukCompleted.any((o) => o.orderId == 'MR-908301'), isTrue);

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();
        final history = await CustomerRepository().getHistoryOrders();
        expect(
          history.any(
            (o) => o.orderId == 'MR-908301' && o.status == 'SELESAI',
          ),
          isTrue,
        );
      },
    );

    test(
      'UpdateMenuPresenter preserves isPreOrder and preOrderEta on update',
      () async {
        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final menus = await SellerRepository().getMenus();
        final poMenu = menus.firstWhere((m) => m.isPreOrder);

        final presenter = UpdateMenuPresenter();
        await presenter.updateMenu(
          initialMenu: poMenu,
          name: poMenu.name,
          priceStr: poMenu.price.toInt().toString(),
          category: poMenu.category,
          description: 'Updated PO description',
          imagePath: poMenu.imagePath,
          isAvailable: false,
        );

        final updatedMenus = await SellerRepository().getMenus();
        final updated = updatedMenus.firstWhere((m) => m.id == poMenu.id);
        expect(updated.isPreOrder, isTrue);
        expect(updated.preOrderEta, poMenu.preOrderEta);
        expect(updated.isAvailable, isFalse);
      },
    );

    test(
      'checkout to s2 before seller_lauk logs in preserves stock deduction and MR-908301',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final store2 = (await CustomerRepository().getStoreById('s2'))!;
        final product2 = (await CustomerRepository().getProductsForStore('s2'))
            .first;
        final initialStock = product2.stock;

        final newOrder = await CustomerRepository().createOrder(
          store: store2,
          item: product2,
          quantity: 3,
          address: 'Jl. A. Yani Km 33',
          paymentMethod: 'COD',
        );

        await AuthRepository().loginSeller(
          email: 'seller.lauk@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final laukMenus = await SellerRepository().getMenus();
        expect(
          laukMenus.firstWhere((m) => m.id == product2.id).stock,
          initialStock - 3,
        );

        final readyOrders = await SellerRepository().getOrdersByStatus(
          'Siap Diambil',
        );
        expect(readyOrders.any((o) => o.orderId == 'MR-908301'), isTrue);
        final newOrders = await SellerRepository().getOrdersByStatus('Baru');
        expect(newOrders.any((o) => o.orderId == newOrder.orderId), isTrue);
      },
    );

    test(
      'two-way chat routes customer reply back to driver order thread',
      () async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await DriverRepository().sendQuickMessageToCustomer(
          orderId: 'MR-908234',
          message: 'Saya sudah di depan rumah kak',
        );

        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        await CustomerRepository().addCustomerReply(
          recipientName: 'Ahmad Kurir (Kurir)',
          message: 'Baik mas, saya keluar sebentar',
          isCourier: true,
        );

        final thread = await DriverRepository().getMessagesForOrder(
          'MR-908234',
        );
        expect(thread.length, 2);
        expect(thread[0]['isCourier'], isTrue);
        expect(thread[1]['isCourier'], isFalse);
        expect(thread[1]['message'], 'Baik mas, saya keluar sebentar');
      },
    );

    test(
      'customer review, store filters/search, and seller payout work end-to-end',
      () async {
        await AuthRepository().loginCustomer(
          email: 'demo@email.com',
          password: 'password123',
        );
        await CustomerRepository().activateForCurrentUser();

        final history = await CustomerRepository().getHistoryOrders();
        final completedOrder = history.first;
        final storeBefore = (await CustomerRepository().getStoreById('s2'))!;

        final reviewed = await CustomerRepository().submitOrderReview(
          order: completedOrder,
          rating: 5,
          comment: 'Marinasi mantap dan cepat sampai!',
        );
        expect(reviewed, isTrue);
        expect(
          CustomerRepository().hasReviewedOrder(completedOrder.orderId),
          isTrue,
        );

        final storeAfter = (await CustomerRepository().getStoreById('s2'))!;
        expect(storeAfter.reviewsCount, storeBefore.reviewsCount + 1);

        final diskonStores = await CustomerRepository().getNearbyStores(
          filter: 'Diskon',
        );
        expect(
          diskonStores.every(
            (s) => s.tags.any((t) => t.toLowerCase().contains('diskon')),
          ),
          isTrue,
        );

        final pepesSearch = await CustomerRepository().getNearbyStores(
          query: 'Pepes patin',
        );
        expect(pepesSearch.map((s) => s.id), contains('s4'));

        await AuthRepository().loginSeller(
          email: 'seller@marirasa.id',
          password: '12345678',
        );
        await SellerRepository().activateForCurrentSeller();

        final balanceBefore = await SellerRepository().getWithdrawableBalance();
        expect(balanceBefore, greaterThanOrEqualTo(70500));

        expect(
          await SellerRepository().requestPayout(
            amount: balanceBefore + 50000,
            destination: 'BCA (123)',
          ),
          isFalse,
        );
        expect(
          await SellerRepository().requestPayout(
            amount: 20000,
            destination: 'BCA (123)',
          ),
          isTrue,
        );
        final balanceAfter = await SellerRepository().getWithdrawableBalance();
        expect(balanceAfter, balanceBefore - 20000);
        final payouts = await SellerRepository().getPayoutHistory();
        expect(payouts.length, 1);
      },
    );
  });

  group('Driver UI Widgets', () {
    testWidgets('DriverLoginScreen renders form and demo credentials', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.theme, home: const DriverLoginScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('KURIR DASHBOARD'), findsOneWidget);
      expect(find.text('driver@marirasa.id'), findsOneWidget);
      expect(find.text('Masuk sebagai Kurir'), findsOneWidget);
      expect(find.text('Daftar Jadi Kurir'), findsOneWidget);
    });

    testWidgets('DriverRegisterScreen renders vehicle options and fields', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.theme, home: const DriverRegisterScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daftar Jadi Kurir'), findsOneWidget);
      expect(find.text('Jenis Kendaraan'), findsOneWidget);
      expect(find.text('Motor'), findsOneWidget);
      expect(find.text('Mobil'), findsOneWidget);
      expect(find.text('Daftar Sekarang'), findsOneWidget);
    });

    testWidgets('DriverMainScreen navigates across all 4 tabs cleanly', (
      WidgetTester tester,
    ) async {
      await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      await DriverRepository().activateForCurrentDriver();

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.theme, home: const DriverMainScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('MariRasa Kurir'), findsOneWidget);
      expect(find.text('Pendapatan Hari Ini'), findsOneWidget);

      await tester.tap(find.text('Pengantaran'));
      await tester.pumpAndSettle();
      expect(find.text('Daftar Pengantaran'), findsOneWidget);

      await tester.tap(find.text('Pendapatan'));
      await tester.pumpAndSettle();
      expect(find.text('Pendapatan Kurir'), findsOneWidget);
      expect(find.text('Tarik Saldo'), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Profil Kurir'), findsOneWidget);
      expect(find.text('Beralih ke Mode Pelanggan'), findsOneWidget);
    });

    testWidgets('DriverDeliveryDetailScreen renders route, status, and CTA', (
      WidgetTester tester,
    ) async {
      await AuthRepository().loginDriver(
        email: 'driver@marirasa.id',
        password: '12345678',
      );
      await DriverRepository().activateForCurrentDriver();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.theme,
          home: const DriverDeliveryDetailScreen(orderId: 'MR-908234'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MR-908234'), findsOneWidget);
      expect(find.text('Tumbas Segar'), findsOneWidget);
      expect(find.text('Sedang Diantar'), findsOneWidget);
      expect(find.text('Selesaikan Pengantaran'), findsOneWidget);
    });

    testWidgets(
      'DriverOrdersScreen enforces COD confirmation dialog before completing COD order',
      (WidgetTester tester) async {
        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();
        await DriverRepository().acceptDelivery('MR-908301');
        await DriverRepository().markPickedUp('MR-908301');

        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.theme, home: const DriverOrdersScreen()),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Aktif'));
        await tester.pumpAndSettle();

        expect(find.text('MR-908301'), findsOneWidget);
        await tester.tap(find.text('Selesaikan').last);
        await tester.pumpAndSettle();

        expect(find.text('Konfirmasi Pengantaran Selesai'), findsOneWidget);
        expect(find.text('Uang COD sudah diterima'), findsOneWidget);
        final confirmBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Selesaikan').last,
        );
        expect(confirmBtn.onPressed, isNull);

        await tester.tap(find.text('Uang COD sudah diterima'));
        await tester.pumpAndSettle();

        final enabledBtn = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Selesaikan').last,
        );
        expect(enabledBtn.onPressed, isNotNull);
      },
    );

    testWidgets(
      'MariRasaApp restores DriverMainScreen when driver session is active',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MariRasaApp());
        await tester.pump();
        expect(find.text('Selamat Datang👋'), findsOneWidget);

        await AuthRepository().loginDriver(
          email: 'driver@marirasa.id',
          password: '12345678',
        );
        await DriverRepository().activateForCurrentDriver();

        await tester.pumpWidget(const MariRasaApp());
        await tester.pumpAndSettle();
        expect(find.text('MariRasa Kurir'), findsOneWidget);
      },
    );

    testWidgets(
      'LoginScreen fits without scrolling and shows Kurir/Driver link on standard and compact screens',
      (WidgetTester tester) async {
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        for (final size in [const Size(390, 844), const Size(360, 640)]) {
          tester.view.devicePixelRatio = 1.0;
          tester.view.physicalSize = size;

          await tester.pumpWidget(
            MaterialApp(theme: AppTheme.theme, home: const LoginScreen()),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SingleChildScrollView), findsNothing);
          expect(find.text('Masuk sebagai Mitra Toko'), findsOneWidget);
          expect(find.text('Masuk sebagai Kurir / Driver'), findsOneWidget);

          final driverLinkBottom = tester
              .getBottomRight(find.text('Masuk sebagai Kurir / Driver'))
              .dy;
          expect(driverLinkBottom, lessThanOrEqualTo(size.height));
        }

        await tester.tap(find.text('Masuk sebagai Kurir / Driver'));
        await tester.pumpAndSettle();
        expect(find.byType(DriverLoginScreen), findsOneWidget);
      },
    );
  });
}
