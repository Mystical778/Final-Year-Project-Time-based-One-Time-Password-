import 'package:supabase_flutter/supabase_flutter.dart';

class OtpService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getAccounts() async {
    final response = await _supabase
        .from('authenticator_accounts')
        .select()
        .order('created_at');
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> addAccount({
    required String secret,
    required String issuer,
    required String accountName,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Not logged in');

    await _supabase.from('authenticator_accounts').insert({
      'user_id': user.id,
      'secret': secret,
      'issuer': issuer,
      'account_name': accountName,
    });
  }

  Future<void> updateAccount({
    required String id,
    required String issuer,
    required String accountName,
  }) async {
    await _supabase.from('authenticator_accounts').update({
      'issuer': issuer,
      'account_name': accountName,
    }).eq('id', id);
  }

  Future<void> deleteAccount(String id) async {
    await _supabase.from('authenticator_accounts').delete().eq('id', id);
  }
}
