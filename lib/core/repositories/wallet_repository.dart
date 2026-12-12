import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/person_model.dart';
import '../../models/wallet_transaction_model.dart';
import '../services/supabase_service.dart';

class WalletRepository {
  final SupabaseClient? _client;

  WalletRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  bool get isConnected => _client != null;

  Future<double?> fetchPlatformFeePercent({bool rethrowOnError = false}) async {
    if (_client == null) return null;
    try {
      final res = await _client
          .from('platform_settings')
          .select('platform_fee_percent')
          .eq('id', 'default')
          .maybeSingle();
      if (res == null) return null;
      return (res['platform_fee_percent'] as num?)?.toDouble();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return null;
    }
  }

  Future<double?> updatePlatformFeePercent(double newPercent) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('update_platform_fee_percent', params: {
        'p_new_percent': newPercent,
      });
      return (res as num?)?.toDouble();
    } catch (_) {
      return null;
    }
  }

  Future<List<WalletTransaction>> fetchTransactions({
    String? userId,
    bool rethrowOnError = false,
  }) async {
    if (_client == null) return [];
    try {
      var query = _client.from('wallet_transactions').select();
      if (userId != null) {
        query = query.eq('user_id', userId);
      }
      final res = await query.order('created_at', ascending: false);
      return (res as List)
          .map((row) => WalletTransaction.fromJson(Map<String, dynamic>.from(row)))
          .toList();
    } catch (_) {
      if (rethrowOnError) rethrow;
      return [];
    }
  }

  Future<WalletTransaction?> topUpWallet({
    required double amount,
    String method = 'GCash',
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('topup_wallet', params: {
        'p_amount': amount,
        'p_method': method,
      });
      if (res is Map<String, dynamic>) {
        return WalletTransaction.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<WalletTransaction?> requestWithdrawal({
    required double amount,
    String account = 'GCash',
    String? payoutQrUrl,
  }) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('request_tutor_withdrawal', params: {
        'p_amount': amount,
        'p_account': account,
        if (payoutQrUrl != null) 'p_qr_url': payoutQrUrl,
      });
      if (res is Map<String, dynamic>) {
        return WalletTransaction.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<WalletTransaction?> approveWithdrawal(String txId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('approve_withdrawal', params: {
        'p_tx_id': txId,
      });
      if (res is Map<String, dynamic>) {
        return WalletTransaction.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<WalletTransaction?> rejectWithdrawal(String txId) async {
    if (_client == null) return null;
    try {
      final res = await _client.rpc('reject_withdrawal', params: {
        'p_tx_id': txId,
      });
      if (res is Map<String, dynamic>) {
        return WalletTransaction.fromJson(res);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Person?> purchaseShopItem({
    required String userId,
    required String itemId,
    required int cost,
    bool useCoins = false,
    bool isCosmetic = false,
    String? itemName,
  }) async {
    if (_client == null) return null;
    final res = await _client.rpc('purchase_shop_item', params: {
      'p_user_id': userId,
      'p_item_id': itemId,
      'p_cost': cost,
      'p_use_coins': useCoins,
      'p_is_cosmetic': isCosmetic,
      if (itemName != null) 'p_item_name': itemName,
    });
    if (res is Map<String, dynamic>) {
      return Person.fromJson(SupabaseService.hydrateProfileJson(res));
    }
    return null;
  }
}
