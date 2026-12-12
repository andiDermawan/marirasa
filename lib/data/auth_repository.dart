import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:ui_marirasa/data/local_database.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String ownerName;
  final List<String> roles;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.ownerName = '',
    List<String>? roles,
  }) : roles = List.unmodifiable(roles ?? [role]);

  bool canUseRole(String value) => roles.contains(value);

  UserModel withRole(String value) => UserModel(
    id: id,
    name: name,
    email: email,
    phone: phone,
    role: value,
    ownerName: ownerName,
    roles: roles,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'role': role,
    'ownerName': ownerName,
    'roles': roles,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    phone: json['phone']?.toString() ?? '',
    role: json['role']?.toString() ?? 'customer',
    ownerName: json['ownerName']?.toString() ?? '',
    roles: (json['roles'] as List?)?.map((role) => role.toString()).toList(),
  );
}

class AuthRepository {
  static final AuthRepository _instance = AuthRepository._internal();
  factory AuthRepository() => _instance;
  AuthRepository._internal();

  Future<void>? _initialization;
  bool _initialized = false;
  final List<Map<String, dynamic>> _accounts = [];
  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _loadFromDatabase().then((_) {
      _initialized = true;
    });
  }

  @visibleForTesting
  void resetForTesting() {
    _accounts.clear();
    _currentUser = null;
    _initialization = null;
    _initialized = false;
  }

  Future<void> _loadFromDatabase() async {
    final database = LocalDatabase.instance;
    await database.initialize();
    final savedAccounts = await database.readJson('auth.accounts');
    if (savedAccounts is List) {
      _accounts
        ..clear()
        ..addAll(
          savedAccounts.map(
            (entry) => _upgradeAccount(Map<String, dynamic>.from(entry as Map)),
          ),
        );
    }
    _ensureDemoAccount(
      user: UserModel(
        id: 'usr_001',
        name: 'Andi Ulin',
        email: 'demo@email.com',
        phone: '081234567890',
        role: 'customer',
        roles: const ['customer'],
      ),
      password: 'password123',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_001',
        name: 'Tumbas Segar',
        email: 'seller@marirasa.id',
        phone: '081987654321',
        role: 'seller',
        roles: const ['customer', 'seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_lauk',
        name: 'Lauk Marinasi',
        email: 'seller.lauk@marirasa.id',
        phone: '081234567802',
        role: 'seller',
        roles: const ['customer', 'seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_iwak',
        name: 'Iwak Marinasi BJB',
        email: 'seller.iwak@marirasa.id',
        phone: '081234567803',
        role: 'seller',
        roles: const ['customer', 'seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'seller_mamang',
        name: 'Mamang Ikan BJB',
        email: 'seller.mamang@marirasa.id',
        phone: '081234567804',
        role: 'seller',
        roles: const ['customer', 'seller'],
      ),
      password: '12345678',
    );
    _ensureDemoAccount(
      user: UserModel(
        id: 'driver_001',
        name: 'Ahmad Kurir',
        email: 'driver@marirasa.id',
        phone: '081234567899',
        role: 'driver',
        roles: const ['customer', 'driver'],
      ),
      password: '12345678',
    );
    await _persistAccounts();
    final savedUser = await database.readJson('auth.current_user');
    if (savedUser is Map) {
      _currentUser = UserModel.fromJson(Map<String, dynamic>.from(savedUser));
    }
  }

  void _ensureDemoAccount({required UserModel user, required String password}) {
    final alreadyExists = _accounts.any(
      (account) =>
          account['id'] == user.id ||
          _normalizeEmail(account['email'] as String? ?? '') ==
              _normalizeEmail(user.email),
    );
    if (alreadyExists) return;
    _accounts.add(_makeAccount(user: user, password: password));
  }

  Map<String, dynamic> _upgradeAccount(Map<String, dynamic> account) {
    final oldRole = account['role']?.toString() ?? 'customer';
    final storedRoles = (account['roles'] as List?)
        ?.map((role) => role.toString())
        .toSet();
    final roles = storedRoles ?? <String>{'customer'};
    roles.add('customer');
    if (oldRole == 'seller') roles.add('seller');
    if (oldRole == 'driver') roles.add('driver');
    return {...account, 'roles': roles.toList()};
  }

  Map<String, dynamic> _makeAccount({
    required UserModel user,
    required String password,
  }) {
    final random = Random.secure();
    final salt = base64Url.encode(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
    return {
      ...user.toJson(),
      'passwordSalt': salt,
      'passwordHash': _passwordHash(password, salt),
    };
  }

  String _passwordHash(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  Future<void> _persistAccounts() =>
      LocalDatabase.instance.writeJson('auth.accounts', _accounts);

  Future<void> _setCurrentUser(UserModel user) async {
    _currentUser = user;
    await LocalDatabase.instance.writeJson('auth.current_user', user.toJson());
  }

  Future<bool> switchRole(String role) async {
    await initialize();
    final user = _currentUser;
    if (user == null || !user.canUseRole(role)) return false;
    if (user.role == role) return true;
    await _setCurrentUser(user.withRole(role));
    return true;
  }

  Future<bool> loginCustomer({
    required String email,
    required String password,
  }) async {
    await initialize();
    final account = _findAccount(email);
    if (account == null ||
        !_accountHasRole(account, 'customer') ||
        account['passwordHash'] !=
            _passwordHash(password, account['passwordSalt'] as String? ?? '')) {
      return false;
    }
    await _setCurrentUser(UserModel.fromJson(account).withRole('customer'));
    return true;
  }

  Future<bool> registerCustomer({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (name.trim().isEmpty || normalizedEmail.isEmpty || password.length < 6) {
      return false;
    }
    if (_accounts.any(
      (account) =>
          _normalizeEmail(account['email'] as String? ?? '') == normalizedEmail,
    )) {
      return false;
    }
    final user = UserModel(
      id: 'usr_${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'customer',
      roles: const ['customer'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    return true;
  }

  Future<bool> loginSeller({
    required String email,
    required String password,
  }) async {
    await initialize();
    final account = _findAccount(email);
    if (account == null ||
        !_accountHasRole(account, 'seller') ||
        account['passwordHash'] !=
            _passwordHash(password, account['passwordSalt'] as String? ?? '')) {
      return false;
    }
    await _setCurrentUser(UserModel.fromJson(account).withRole('seller'));
    return true;
  }

  Future<bool> registerSeller({
    required String storeName,
    required String ownerName,
    required String email,
    required String phone,
    required String address,
    required String password,
  }) async {
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (storeName.trim().isEmpty ||
        ownerName.trim().isEmpty ||
        phone.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        password.length < 6) {
      return false;
    }
    final existingAccount = _findAccount(normalizedEmail);
    if (existingAccount != null) {
      final existingSalt = existingAccount['passwordSalt'] as String? ?? '';
      if (existingAccount['passwordHash'] !=
          _passwordHash(password, existingSalt)) {
        return false;
      }
      if (_accountHasRole(existingAccount, 'seller')) return false;
      final roles =
          (existingAccount['roles'] as List?)
              ?.map((role) => role.toString())
              .toSet() ??
          <String>{'customer'};
      roles
        ..add('customer')
        ..add('seller');
      existingAccount['roles'] = roles.toList();
      await _persistAccounts();
      await _setCurrentUser(
        UserModel.fromJson(existingAccount).withRole('seller'),
      );
      await LocalDatabase.instance.writeJson(
        'seller.user.${existingAccount['id']}.registration',
        {'address': address.trim(), 'ownerName': ownerName.trim()},
      );
      return true;
    }
    final user = UserModel(
      id: 'seller_${DateTime.now().microsecondsSinceEpoch}',
      name: ownerName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'seller',
      ownerName: ownerName.trim(),
      roles: const ['customer', 'seller'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    await LocalDatabase.instance.writeJson(
      'seller.user.${user.id}.registration',
      {'address': address.trim(), 'ownerName': ownerName.trim()},
    );
    return true;
  }

  Future<bool> loginDriver({
    required String email,
    required String password,
  }) async {
    await initialize();
    final account = _findAccount(email);
    if (account == null ||
        !_accountHasRole(account, 'driver') ||
        account['passwordHash'] !=
            _passwordHash(password, account['passwordSalt'] as String? ?? '')) {
      return false;
    }
    await _setCurrentUser(UserModel.fromJson(account).withRole('driver'));
    return true;
  }

  Future<bool> registerDriver({
    required String fullName,
    required String email,
    required String phone,
    required String vehicleType,
    required String vehicleName,
    required String plateNumber,
    required String password,
  }) async {
    await initialize();
    final normalizedEmail = _normalizeEmail(email);
    if (fullName.trim().isEmpty ||
        phone.trim().isEmpty ||
        normalizedEmail.isEmpty ||
        vehicleName.trim().isEmpty ||
        plateNumber.trim().isEmpty ||
        password.length < 6) {
      return false;
    }
    final existingAccount = _findAccount(normalizedEmail);
    if (existingAccount != null) {
      final existingSalt = existingAccount['passwordSalt'] as String? ?? '';
      if (existingAccount['passwordHash'] !=
          _passwordHash(password, existingSalt)) {
        return false;
      }
      if (_accountHasRole(existingAccount, 'driver')) return false;
      final roles =
          (existingAccount['roles'] as List?)
              ?.map((role) => role.toString())
              .toSet() ??
          <String>{'customer'};
      roles
        ..add('customer')
        ..add('driver');
      existingAccount['roles'] = roles.toList();
      await _persistAccounts();
      await _setCurrentUser(
        UserModel.fromJson(existingAccount).withRole('driver'),
      );
      await LocalDatabase.instance.writeJson(
        'driver.user.${existingAccount['id']}.registration',
        {
          'vehicleType': vehicleType.trim(),
          'vehicleName': vehicleName.trim(),
          'plateNumber': plateNumber.trim().toUpperCase(),
        },
      );
      return true;
    }
    final user = UserModel(
      id: 'driver_${DateTime.now().microsecondsSinceEpoch}',
      name: fullName.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      role: 'driver',
      roles: const ['customer', 'driver'],
    );
    _accounts.add(_makeAccount(user: user, password: password));
    await _persistAccounts();
    await _setCurrentUser(user);
    await LocalDatabase.instance.writeJson(
      'driver.user.${user.id}.registration',
      {
        'vehicleType': vehicleType.trim(),
        'vehicleName': vehicleName.trim(),
        'plateNumber': plateNumber.trim().toUpperCase(),
      },
    );
    return true;
  }

  Map<String, dynamic>? _findAccount(String email) {
    final identifier = email.trim().toLowerCase();
    for (final account in _accounts) {
      if (_normalizeEmail(account['email'] as String? ?? '') == identifier ||
          (account['phone'] as String? ?? '').replaceAll(' ', '') ==
              identifier.replaceAll(' ', '')) {
        return account;
      }
    }
    return null;
  }

  bool _accountHasRole(Map<String, dynamic> account, String role) {
    final roles = (account['roles'] as List?)
        ?.map((value) => value.toString())
        .toSet();
    return roles?.contains(role) ??
        (role == 'customer' || account['role'] == role);
  }

  Future<void> logout() async {
    await initialize();
    _currentUser = null;
    await LocalDatabase.instance.delete('auth.current_user');
  }
}
