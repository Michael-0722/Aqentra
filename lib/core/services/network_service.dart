import 'dart:async';
import '../config/supabase_config.dart';
import 'network_probe_stub.dart'
    if (dart.library.io) 'network_probe_io.dart';

/// Lightweight reachability checker for Aqentra's Supabase backend.
/// Avoids persistent background timers when idle so widget tests stay clean,
/// and only runs recovery checks while offline when auto-recovery is enabled.
class NetworkService {
  final Future<bool> Function()? _probeOverride;
  final Duration timeout;

  NetworkService({
    Future<bool> Function()? probeOverride,
    this.timeout = const Duration(seconds: 4),
  }) : _probeOverride = probeOverride;

  /// Checks whether Aqentra can reach the configured Supabase endpoint.
  Future<bool> checkReachability() async {
    if (_probeOverride != null) {
      try {
        return await _probeOverride().timeout(timeout);
      } catch (_) {
        return false;
      }
    }

    if (!SupabaseConfig.isConfigured) {
      return true;
    }

    final healthUrl = '${SupabaseConfig.supabaseUrl}/auth/v1/health';
    return probeEndpointReachability(
      healthUrl,
      headers: <String, String>{
        'apikey': SupabaseConfig.supabaseAnonKey,
      },
      timeout: timeout,
    );
  }
}
