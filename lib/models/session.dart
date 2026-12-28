import '../core/api/json.dart';
import 'enums.dart';

/// What the person picks on the login page. The server decides the real role; see `AuthController.login`.
enum AccountType {
  dealer('تاجر', {UserRole.dealer},
      appName: 'تطبيق تجّار هيونداي', slogan: 'كل سياراتك بين يديك', loginHint: 'ادخل برقم التاجر', userNameLabel: 'رقم التاجر'),
  warehouse('أمين مخزن', {UserRole.warehouseKeeper, UserRole.warehouseManager},
      appName: 'تطبيق مخازن هيونداي', slogan: 'من المخزن إلى التاجر', loginHint: 'أمين المخزن', userNameLabel: 'اسم المستخدم');

  const AccountType(this.label, this.roles, {required this.appName, required this.slogan, required this.loginHint, required this.userNameLabel});
  final String label;
  final Set<UserRole> roles;
  final String appName;
  final String slogan;
  final String loginHint;
  final String userNameLabel;

  static AccountType? of(UserRole role) {
    for (final type in values) {
      if (type.roles.contains(role)) return type;
    }
    return null;
  }
}

class Me {
  const Me({
    required this.id,
    required this.userName,
    required this.fullName,
    required this.role,
    required this.mustChangePassword,
    this.phone,
    this.warehouseId,
    this.warehouseName,
    this.dealerNumber,
    this.dealerName,
  });

  factory Me.fromJson(Json json) => Me(
        id: json.str('id'),
        userName: json.str('userName'),
        fullName: json.str('fullName'),
        phone: json.strOrNull('phone'),
        role: json.enumeration('role', UserRole.values, UserRole.unknown),
        warehouseId: json.strOrNull('warehouseId'),
        warehouseName: json.strOrNull('warehouseName'),
        dealerNumber: json.strOrNull('dealerNumber'),
        dealerName: json.strOrNull('dealerName'),
        mustChangePassword: json.flag('mustChangePassword'),
      );

  final String id;
  final String userName;
  final String fullName;
  final String? phone;
  final UserRole role;
  final String? warehouseId;
  final String? warehouseName;
  final String? dealerNumber;
  final String? dealerName;
  final bool mustChangePassword;

  AccountType? get accountType => AccountType.of(role);
}
