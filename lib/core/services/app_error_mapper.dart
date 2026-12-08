import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Centralizes error classification and user-friendly messaging across Aqentra.
/// Works identically across Android, iOS, Web, and Desktop without leaking raw
/// Dart/socket exception strings to users.
class AppErrorMapper {
  AppErrorMapper._();

  static const String offlineMessage =
      'No internet connection. Check your Wi-Fi or mobile data and try again.';
  static const String timeoutMessage =
      'Connection timed out. Check your internet signal and try again.';

  static const List<String> _networkPatterns = <String>[
    'socketexception',
    'failed host lookup',
    'network is unreachable',
    'software caused connection abort',
    'connection refused',
    'connection reset',
    'connection closed',
    'connection terminated',
    'no address associated with hostname',
    'Temporary failure in name resolution',
    'clientexception',
    'handshakeexception',
    'xmlhttprequest error',
    'failed to fetch',
    'networkerror',
    'net::err_',
    'authretryablefetchexception',
  ];

  /// Returns `true` when [error] represents connectivity loss, DNS failure,
  /// dropped sockets, or request timeouts.
  static bool isNetworkError(Object? error) {
    if (error == null) return false;
    if (error is PostgrestException) return false;
    if (error is TimeoutException) return true;
    if (error is AuthRetryableFetchException) return true;

    final raw = '${error.runtimeType} $error'.toLowerCase();
    if (raw.contains('timed out') || raw.contains('timeoutexception')) {
      return true;
    }
    for (final pattern in _networkPatterns) {
      if (raw.contains(pattern.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  /// Returns `true` specifically for timeout errors.
  static bool isTimeoutError(Object? error) {
    if (error == null) return false;
    if (error is TimeoutException) return true;
    final raw = error.toString().toLowerCase();
    return raw.contains('timed out') || raw.contains('timeoutexception');
  }

  /// Maps any Dart/Supabase exception into a clean, actionable user message.
  static String friendlyMessage(
    Object? error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error == null) return fallback;

    if (isTimeoutError(error)) {
      return timeoutMessage;
    }
    if (isNetworkError(error)) {
      return offlineMessage;
    }

    if (error is AuthException) {
      final msg = error.message.trim();
      final lower = msg.toLowerCase();
      if (isNetworkError(msg)) {
        return offlineMessage;
      }
      if (lower.contains('invalid login credentials') ||
          lower.contains('invalid_credentials')) {
        return 'Incorrect UM email or password.';
      }
      if (lower.contains('email not confirmed')) {
        return 'Email not confirmed yet. Please check your UM inbox.';
      }
      if (lower.contains('already registered') ||
          lower.contains('already exists')) {
        return 'An account with this UM email already exists.';
      }
      if (lower.contains('rate limit') || lower.contains('too many requests')) {
        return 'Too many attempts. Please wait a moment before trying again.';
      }
      if (lower.contains('otp') && lower.contains('expired')) {
        return 'Confirmation code expired. Request a new code and try again.';
      }
      return msg.isNotEmpty ? msg : fallback;
    }

    if (error is PostgrestException) {
      final code = error.code ?? '';
      final msg = error.message.trim();
      final lower = msg.toLowerCase();
      if (code == '42501' || lower.contains('row-level security') || lower.contains('platform admin access required')) {
        return 'You do not have permission to perform this action.';
      }
      if (code == '23505' || lower.contains('duplicate key')) {
        return 'This item has already been submitted.';
      }
      if (code == 'PGRST301' || lower.contains('jwt expired')) {
        return 'Your session expired. Please sign in again.';
      }
      return msg.isNotEmpty ? msg : fallback;
    }

    final text = error.toString().trim();
    if (text.isEmpty) return fallback;

    final cleaned = text
        .replaceFirst(RegExp(r'^(Exception|StateError|ArgumentError):\s*'), '')
        .trim();

    if (cleaned.isEmpty ||
        cleaned.startsWith('Instance of ') ||
        cleaned.contains('StackTrace')) {
      return fallback;
    }
    return cleaned;
  }
}
