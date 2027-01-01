import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_models.dart';

class BranchSendResult {
  final bool success;
  final String message;

  const BranchSendResult({required this.success, required this.message});
}

class BranchSyncService {
  static HttpServer? _server;
  static int? _listeningPort;
  static String _currentBranchName = 'فرع تجريبي';
  static String? _lastError;
  static void Function(PosOrder order)? _onOrderReceived;

  static bool get isListening => _server != null;
  static int? get listeningPort => _listeningPort;
  static String? get lastError => _lastError;

  static Future<bool> startServer({
    required int port,
    required String branchName,
    required void Function(PosOrder order) onOrderReceived,
  }) async {
    if (kIsWeb) return false;
    _currentBranchName = branchName;
    _onOrderReceived = onOrderReceived;
    _lastError = null;

    if (_server != null && _listeningPort == port) {
      return true;
    }
    await stopServer();

    try {
      final server =
          await HttpServer.bind(InternetAddress.anyIPv4, port, shared: true);
      _server = server;
      _listeningPort = port;

      server.listen((HttpRequest request) async {
        request.response.headers.contentType = ContentType.json;
        request.response.headers
            .add('Access-Control-Allow-Origin', '*');
        request.response.headers
            .add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
        request.response.headers
            .add('Access-Control-Allow-Headers', 'Content-Type');

        if (request.method == 'OPTIONS') {
          request.response.statusCode = HttpStatus.ok;
          await request.response.close();
          return;
        }

        try {
          if (request.method == 'GET' && request.uri.path == '/api/ping') {
            request.response.statusCode = HttpStatus.ok;
            request.response.write(jsonEncode({
              'ok': true,
              'app': 'RestoZone',
              'branch': _currentBranchName,
              'port': _listeningPort,
              'timestamp': DateTime.now().toIso8601String(),
            }));
          } else if (request.method == 'POST' &&
              request.uri.path == '/api/orders') {
            final body = await utf8.decoder.bind(request).join();
            final decoded = jsonDecode(body) as Map<String, dynamic>;
            final order = PosOrder.fromJson(decoded);
            _onOrderReceived?.call(order);
            request.response.statusCode = HttpStatus.ok;
            request.response.write(jsonEncode({
              'ok': true,
              'orderId': order.id,
              'orderNumber': order.orderNumber,
              'receivedBy': _currentBranchName,
            }));
          } else {
            request.response.statusCode = HttpStatus.notFound;
            request.response.write(jsonEncode({'ok': false, 'error': '404'}));
          }
        } catch (e) {
          request.response.statusCode = HttpStatus.badRequest;
          request.response
              .write(jsonEncode({'ok': false, 'error': e.toString()}));
        } finally {
          await request.response.close();
        }
      });
      return true;
    } catch (e) {
      _lastError = e.toString();
      _server = null;
      _listeningPort = null;
      return false;
    }
  }

  static Future<void> stopServer() async {
    try {
      await _server?.close(force: true);
    } catch (_) {}
    _server = null;
    _listeningPort = null;
  }

  static Uri _buildUri(BranchConfig branch, String path) {
    final raw = branch.publicIp.trim().replaceAll(RegExp(r'/+$'), '');
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final base = Uri.parse(raw);
      return base.replace(
        port: base.hasPort ? base.port : branch.port,
        path: path,
      );
    }
    if (raw.contains(':')) {
      return Uri.parse('http://$raw$path');
    }
    return Uri.parse('http://$raw:${branch.port}$path');
  }

  static Future<BranchSendResult> sendOrderToBranch({
    required BranchConfig branch,
    required PosOrder order,
  }) async {
    if (kIsWeb) {
      return const BranchSendResult(
          success: false, message: 'غير مدعوم على المتصفح');
    }
    if (branch.publicIp.trim().isEmpty) {
      return BranchSendResult(
        success: false,
        message: 'لم يتم تحديد أي بي إنترنت لفرع ${branch.name}',
      );
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = _buildUri(branch, '/api/orders');
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(order.toJson())));
      final resp = await req.close().timeout(const Duration(seconds: 6));
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return BranchSendResult(
          success: true,
          message:
              'تم إرسال الأوردر عبر الإنترنت إلى ${branch.name} (${branch.publicIp})',
        );
      }
      return BranchSendResult(
        success: false,
        message: 'رد غير متوقع من الفرع (${resp.statusCode}): $body',
      );
    } catch (e) {
      return BranchSendResult(
        success: false,
        message: 'تعذر الوصول إلى ${branch.name} (${branch.publicIp}): $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<BranchSendResult> pingBranch(BranchConfig branch) async {
    if (kIsWeb) {
      return const BranchSendResult(
          success: false, message: 'غير مدعوم على المتصفح');
    }
    if (branch.publicIp.trim().isEmpty) {
      return const BranchSendResult(
          success: false, message: 'يرجى إدخال أي بي الإنترنت للفرع أولاً');
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 5);
    try {
      final uri = _buildUri(branch, '/api/ping');
      final req = await client.getUrl(uri);
      final resp = await req.close().timeout(const Duration(seconds: 5));
      final body = await utf8.decoder.bind(resp).join();
      if (resp.statusCode == 200) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        final remoteBranch = data['branch']?.toString() ?? branch.name;
        return BranchSendResult(
          success: true,
          message: 'متصل بنجاح مع ($remoteBranch) على ${uri.host}:${uri.port}',
        );
      }
      return BranchSendResult(
        success: false,
        message: 'فشل الاتصال (${resp.statusCode})',
      );
    } catch (e) {
      return BranchSendResult(
        success: false,
        message: 'لا يوجد استجابة من ${branch.publicIp}: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  static Future<String?> fetchPublicIp() async {
    if (kIsWeb) return null;
    for (final url in [
      'https://api.ipify.org?format=text',
      'https://ifconfig.me/ip',
    ]) {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 5);
      try {
        final req = await client.getUrl(Uri.parse(url));
        final resp = await req.close().timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final ip = (await utf8.decoder.bind(resp).join()).trim();
          if (ip.isNotEmpty) return ip;
        }
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    }
    return null;
  }
}
