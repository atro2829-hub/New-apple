import 'dart:developer' as developer;

import 'package:firebase_database/firebase_database.dart';

import 'firebase_service.dart';
import 'database_service.dart';

// =============================================================================
// AppService – business logic for Apple.NET
// =============================================================================

/// Central business-logic service that orchestrates multi-step Firebase
/// operations (purchases, redemptions, deposits, etc.) with atomic updates
/// and rate limiting.
class AppService {
  AppService._();

  // ---------------------------------------------------------------------------
  // Rate limiting
  // ---------------------------------------------------------------------------

  static const int _maxPurchasesPerMinute = 5;
  static final Map<String, List<DateTime>> _purchaseTimestamps = {};

  static bool _isRateLimited(String uid) {
    final now = DateTime.now();
    _purchaseTimestamps[uid]?.removeWhere(
      (ts) => now.difference(ts).inSeconds > 60,
    );
    final count = _purchaseTimestamps[uid]?.length ?? 0;
    return count >= _maxPurchasesPerMinute;
  }

  static void _recordPurchase(String uid) {
    _purchaseTimestamps.putIfAbsent(uid, () => []);
    _purchaseTimestamps[uid]!.add(DateTime.now());
  }

  // ---------------------------------------------------------------------------
  // Code normalization
  // ---------------------------------------------------------------------------

  static String normalizeCode(String code) {
    return code
        .trim()
        .toUpperCase()
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('۰', '0')
        .replaceAll('۱', '1')
        .replaceAll('۲', '2')
        .replaceAll('۳', '3')
        .replaceAll('۴', '4')
        .replaceAll('۵', '5')
        .replaceAll('۶', '6')
        .replaceAll('۷', '7')
        .replaceAll('۸', '8')
        .replaceAll('۹', '9');
  }

  // ---------------------------------------------------------------------------
  // WhatsApp link generation
  // ---------------------------------------------------------------------------

  static String whatsappLink(String phoneNumber, {String? message}) {
    final cleaned = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    final uri = Uri.parse('https://wa.me/$cleaned');
    if (message != null && message.isNotEmpty) {
      return uri.replace(queryParameters: {'text': message}).toString();
    }
    return uri.toString();
  }

  // ---------------------------------------------------------------------------
  // Card purchase flow (atomic)
  // ---------------------------------------------------------------------------

  static Future<String> purchaseCard({
    required String cardId,
    required String networkId,
    required String networkName,
    required int price,
    required String cardCode,
  }) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;

    if (_isRateLimited(uid)) {
      throw Exception('محاولات كثيرة، حاول لاحقاً');
    }

    developer.log('purchaseCard: uid=$uid cardId=$cardId', name: 'AppService');

    // Step 1: Mark card as used atomically
    final cardRef = FirebaseService.ref('cards/$cardId');
    final cardResult = await cardRef.runTransaction((mutableData) {
      if (mutableData == null) {
        return Transaction.abort();
      }
      final map = _castToMap(mutableData);
      if (map['isUsed'] == true || map['used'] == true) {
        return Transaction.abort();
      }
      return Transaction.success({
        ...map,
        'isUsed': true,
        'usedBy': uid,
        'usedAt': ServerValue.timestamp,
      });
    });

    if (!cardResult.committed) {
      throw Exception('الكارت غير متاح أو مستخدم بالفعل');
    }

    // Step 2: Deduct balance
    final balanceRef = FirebaseService.ref('users/$uid/balance');
    final balanceResult = await balanceRef.runTransaction((mutableData) {
      final current = (mutableData as num?)?.toInt() ?? 0;
      if (current < price) {
        return Transaction.abort();
      }
      return Transaction.success(current - price);
    });

    if (!balanceResult.committed) {
      // Rollback
      await cardRef.update({'isUsed': false, 'usedBy': null, 'usedAt': null});
      throw Exception('رصيدك غير كافي');
    }

    // Step 3: Create order
    final now = ServerValue.timestamp;
    final orderId = await DatabaseService.push('orders', {
      'userId': uid,
      'cardId': cardId,
      'networkId': networkId,
      'networkName': networkName,
      'price': price,
      'cardCode': cardCode,
      'type': 'purchase',
      'status': 'completed',
      'createdAt': now,
    });

    // Step 4: Credit history
    await DatabaseService.push('credit/$uid', {
      'type': 'purchase',
      'amount': -price,
      'description': 'شراء كارت $networkName',
      'orderId': orderId,
      'createdAt': now,
    });

    // Step 5: Notification
    await DatabaseService.push('notifications/$uid', {
      'title': 'تم الشراء بنجاح',
      'body': 'تم شراء كارت $networkName بقيمة $price ريال',
      'type': 'purchase',
      'isRead': false,
      'orderId': orderId,
      'createdAt': now,
    });

    _recordPurchase(uid);
    return orderId;
  }

  // ---------------------------------------------------------------------------
  // Redeem code flow
  // ---------------------------------------------------------------------------

  static Future<int> redeemCode(String rawCode) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;
    final code = normalizeCode(rawCode);

    // Look up the code
    final snapshot = await FirebaseService.ref('redeemCodeLookup/$code').get();
    if (!snapshot.exists || snapshot.value == null) {
      throw Exception('الكود غير صالح');
    }

    final codeId = snapshot.value.toString();
    final codeDataSnap = await FirebaseService.ref('redeemCodes/$codeId').get();
    if (!codeDataSnap.exists || codeDataSnap.value == null) {
      throw Exception('الكود غير صالح');
    }

    final codeData = DatabaseService.castMap(codeDataSnap.value);
    if (codeData['isUsed'] == true) {
      throw Exception('الكود مستخدم بالفعل');
    }

    final amount = (codeData['amount'] as num?)?.toInt() ?? 0;

    // Atomically mark code as used
    final codeRef = FirebaseService.ref('redeemCodes/$codeId');
    final result = await codeRef.runTransaction((mutableData) {
      if (mutableData == null) return Transaction.abort();
      final map = _castToMap(mutableData);
      if (map['isUsed'] == true) return Transaction.abort();
      return Transaction.success({
        ...map,
        'isUsed': true,
        'usedBy': uid,
        'usedAt': ServerValue.timestamp,
      });
    });

    if (!result.committed) {
      throw Exception('الكود مستخدم بالفعل');
    }

    // Add balance
    final now = ServerValue.timestamp;
    await _addToBalance(uid, amount);

    // Credit history
    await DatabaseService.push('credit/$uid', {
      'type': 'redeem',
      'amount': amount,
      'description': 'شحن كود',
      'code': code,
      'createdAt': now,
    });

    // Notification
    await DatabaseService.push('notifications/$uid', {
      'title': 'تم الشحن بنجاح',
      'body': 'تم شحن رصيدك بـ $amount ريال',
      'type': 'general',
      'isRead': false,
      'createdAt': now,
    });

    return amount;
  }

  static Future<int> redeemSharedCode(String rawCode) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;
    final code = normalizeCode(rawCode);

    final snapshot = await FirebaseService.ref('sharedRedeemCodeLookup/$code').get();
    if (!snapshot.exists || snapshot.value == null) {
      throw Exception('الكود غير صالح');
    }

    final codeId = snapshot.value.toString();
    final codeDataSnap = await FirebaseService.ref('sharedRedeemCodes/$codeId').get();
    if (!codeDataSnap.exists || codeDataSnap.value == null) {
      throw Exception('الكود غير صالح');
    }

    final codeData = DatabaseService.castMap(codeDataSnap.value);

    // Check if user already redeemed
    final redeemedBySnap = await FirebaseService.ref('sharedRedeemCodes/$codeId/redeemedBy/$uid').get();
    if (redeemedBySnap.exists) {
      throw Exception('لقد استخدمت هذا الكود مسبقاً');
    }

    final maxRed = (codeData['maxRedemptions'] as num?)?.toInt() ?? 0;
    final currentRed = (codeData['currentRedemptions'] as num?)?.toInt() ?? 0;
    if (maxRed > 0 && currentRed >= maxRed) {
      throw Exception('الكود وصل للحد الأقصى من الاستخدام');
    }

    final amount = (codeData['amount'] as num?)?.toInt() ?? 0;

    // Record redemption
    final now = ServerValue.timestamp;
    await FirebaseService.ref('sharedRedeemCodes/$codeId/redeemedBy/$uid').set({
      'uid': uid,
      'name': user.displayName ?? '',
      'redeemedAt': now,
    });

    // Increment counter
    await FirebaseService.ref('sharedRedeemCodes/$codeId/currentRedemptions')
        .set(ServerValue.increment(1));

    // Add balance
    await _addToBalance(uid, amount);

    // Credit history
    await DatabaseService.push('credit/$uid', {
      'type': 'redeem',
      'amount': amount,
      'description': 'شحن كود مشترك',
      'code': code,
      'createdAt': now,
    });

    // Notification
    await DatabaseService.push('notifications/$uid', {
      'title': 'تم الشحن بنجاح',
      'body': 'تم شحن رصيدك بـ $amount ريال (كود مشترك)',
      'type': 'general',
      'isRead': false,
      'createdAt': now,
    });

    return amount;
  }

  // ---------------------------------------------------------------------------
  // Deposit request flow
  // ---------------------------------------------------------------------------

  static Future<String> requestDeposit({
    required String userId,
    required String userName,
    required String userEmail,
    required String bankId,
    required String bankName,
    required int amount,
    required String referenceNumber,
    String? receiptImageBase64,
  }) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;

    if (amount <= 0) throw Exception('المبلغ غير صالح');

    final now = ServerValue.timestamp;
    final depositId = await DatabaseService.push('depositRequests', {
      'userId': uid,
      'userName': userName,
      'userEmail': userEmail,
      'bankId': bankId,
      'bankName': bankName,
      'amount': amount,
      'referenceNumber': referenceNumber,
      'receiptImageBase64': receiptImageBase64 ?? '',
      'status': 'pending',
      'createdAt': now,
    });

    // Admin notification
    await DatabaseService.push('notifications/admin', {
      'title': 'طلب إيداع جديد',
      'body': '$userName طلب إيداع $amount ريال',
      'type': 'new_deposit_request',
      'isRead': false,
      'depositId': depositId,
      'createdAt': now,
    });

    return depositId;
  }

  // ---------------------------------------------------------------------------
  // Starlink order flow
  // ---------------------------------------------------------------------------

  static Future<String> placeStarlinkOrder({
    required String productId,
    required String productName,
    required double priceUSD,
    String? phone,
    String? notes,
  }) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;

    final now = ServerValue.timestamp;
    final orderId = await DatabaseService.push('starlinkOrders', {
      'userId': uid,
      'userName': user.displayName ?? '',
      'userEmail': user.email ?? '',
      'userPhone': phone ?? '',
      'productId': productId,
      'productName': productName,
      'priceUSD': priceUSD,
      'status': 'pending',
      'notes': notes ?? '',
      'createdAt': now,
    });

    // Notification
    await DatabaseService.push('notifications/$uid', {
      'title': 'تم الطلب بنجاح',
      'body': 'تم طلب $productName',
      'type': 'general',
      'isRead': false,
      'orderId': orderId,
      'createdAt': now,
    });

    return orderId;
  }

  // ---------------------------------------------------------------------------
  // Subscription flow
  // ---------------------------------------------------------------------------

  static Future<String> subscribe({
    required String networkId,
    required String networkName,
    required String planId,
    required String planName,
    required int price,
    required int durationDays,
  }) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) throw Exception('يجب تسجيل الدخول أولاً');
    final uid = user.uid;

    if (_isRateLimited(uid)) {
      throw Exception('محاولات كثيرة، حاول لاحقاً');
    }

    developer.log('subscribe: uid=$uid planId=$planId', name: 'AppService');

    // Step 1: Deduct balance
    final balanceRef = FirebaseService.ref('users/$uid/balance');
    final balanceResult = await balanceRef.runTransaction((mutableData) {
      final current = (mutableData as num?)?.toInt() ?? 0;
      if (current < price) {
        return Transaction.abort();
      }
      return Transaction.success(current - price);
    });

    if (!balanceResult.committed) {
      throw Exception('رصيدك غير كافي');
    }

    // Step 2: Create subscription
    final now = ServerValue.timestamp;
    final subId = await DatabaseService.push('subscriptions/$uid', {
      'uid': uid,
      'networkId': networkId,
      'networkName': networkName,
      'planId': planId,
      'planName': planName,
      'price': price,
      'durationDays': durationDays,
      'isActive': true,
      'autoRenew': false,
      'activatedAt': now,
      'expiresAt': now,
      'createdAt': now,
    });

    // Step 3: Credit history
    await DatabaseService.push('credit/$uid', {
      'type': 'subscription',
      'amount': -price,
      'description': 'اشتراك في خطة $planName',
      'subscriptionId': subId,
      'createdAt': now,
    });

    // Step 4: Notification
    await DatabaseService.push('notifications/$uid', {
      'title': 'تم الاشتراك بنجاح',
      'body': 'تم الاشتراك في $planName بقيمة $price ريال',
      'type': 'subscription',
      'isRead': false,
      'subscriptionId': subId,
      'createdAt': now,
    });

    _recordPurchase(uid);
    return subId;
  }

  // ---------------------------------------------------------------------------
  // Admin helpers
  // ---------------------------------------------------------------------------

  static Future<void> approveDeposit({
    required String userId,
    required String depositId,
    required int amount,
  }) async {
    final now = ServerValue.timestamp;

    await DatabaseService.update('depositRequests/$depositId', {
      'status': 'approved',
    });

    await _addToBalance(userId, amount);

    await DatabaseService.push('credit/$userId', {
      'type': 'deposit',
      'amount': amount,
      'description': 'إيداع معتمد',
      'depositId': depositId,
      'createdAt': now,
    });

    await DatabaseService.push('notifications/$userId', {
      'title': 'تم قبول الإيداع',
      'body': 'تم إضافة $amount ريال إلى رصيدك',
      'type': 'deposit_approved',
      'isRead': false,
      'depositId': depositId,
      'createdAt': now,
    });
  }

  static Future<void> rejectDeposit({
    required String userId,
    required String depositId,
    String? reason,
  }) async {
    await DatabaseService.update('depositRequests/$depositId', {
      'status': 'rejected',
      'rejectionReason': reason ?? '',
    });

    await DatabaseService.push('notifications/$userId', {
      'title': 'تم رفض الإيداع',
      'body': reason != null ? 'السبب: $reason' : 'تم رفض طلب الإيداع',
      'type': 'deposit_rejected',
      'isRead': false,
      'depositId': depositId,
      'createdAt': ServerValue.timestamp,
    });
  }

  // ---------------------------------------------------------------------------
  // Notification helpers
  // ---------------------------------------------------------------------------

  static Future<void> markNotificationRead(String notificationId) async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) return;
    await DatabaseService.update('notifications/${user.uid}/$notificationId', {
      'isRead': true,
    });
  }

  static Future<void> markAllNotificationsRead() async {
    final user = FirebaseService.auth.currentUser;
    if (user == null) return;
    final uid = user.uid;

    final snapshot = await FirebaseService.ref('notifications/$uid').get();
    if (!snapshot.exists) return;

    final Map<String, dynamic> updates = {};
    for (final child in snapshot.children) {
      updates['${child.key}/isRead'] = true;
    }
    await DatabaseService.update('notifications/$uid', updates);
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  static Map<String, dynamic> _castToMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map<String, dynamic>(
        (k, v) => MapEntry(k.toString(), v),
      );
    }
    return {};
  }

  static Future<void> _addToBalance(String uid, int amount) async {
    final balanceRef = FirebaseService.ref('credit/$uid/amount');
    await balanceRef.runTransaction((mutableData) {
      final current = (mutableData as num?)?.toInt() ?? 0;
      return Transaction.success(current + amount);
    });
  }
}
