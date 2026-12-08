import 'dart:async';
import 'dart:io';

Future<bool> probeEndpointReachability(
  String url, {
  Map<String, String> headers = const {},
  Duration timeout = const Duration(seconds: 4),
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return false;

  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(uri).timeout(timeout);
    headers.forEach(request.headers.set);
    final response = await request.close().timeout(timeout);
    await response.drain<void>().timeout(timeout);
    // Any HTTP response from the host proves network reachability.
    return response.statusCode > 0;
  } catch (_) {
    return false;
  } finally {
    client.close(force: true);
  }
}
