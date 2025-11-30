import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'exceptions/camera_exceptions.dart';

/// RPC 客户端 - 处理与相机的 JSON-RPC 通信
class RpcClient {
  final String _serviceUrl;
  int _connectionTimeout = 1000;
  int _requestId = 1;

  RpcClient(this._serviceUrl);

  void setConnectionTimeout(int timeout) {
    _connectionTimeout = timeout;
  }

  /// 发送 RPC 请求
  Future<Map<String, dynamic>> send(String method, [List<dynamic>? params]) async {
    final requestBody = {
      'method': method,
      'params': params ?? [],
      'id': _requestId++,
      'version': '1.0',
    };

    try {
      final response = await http
          .post(
            Uri.parse(_serviceUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(requestBody),
          )
          .timeout(Duration(milliseconds: _connectionTimeout));

      if (response.statusCode != 200) {
        throw RpcException(
          'HTTP error: ${response.statusCode}',
          response.statusCode,
        );
      }

      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      
      // 检查是否有错误
      if (responseData.containsKey('error')) {
        final error = responseData['error'] as List;
        final errorCode = error[0] as int;
        final errorMessage = error.length > 1 ? error[1] as String : 'Unknown error';
        throw RpcException(errorMessage, errorCode);
      }

      return responseData;
    } on TimeoutException {
      throw RpcException('Request timeout');
    } catch (e) {
      if (e is RpcException) rethrow;
      throw RpcException('Request failed', null, e);
    }
  }

  /// Hello 握手
  Future<void> sayHello() async {
    // 1. 获取应用信息
    final appInfoResponse = await send('getApplicationInfo');
    final appInfoResult = getResult(appInfoResponse);
    
    if (appInfoResult is List && appInfoResult.isNotEmpty) {
      final appName = appInfoResult[0] as String? ?? 'Unknown';
      final version = appInfoResult[1] as String? ?? '0.0.0';
      print('Camera App: $appName, Version: $version');
    }
    
    // 2. 获取可用 API 列表
    final apiListResponse = await send('getAvailableApiList');
    final apiListResult = getResult(apiListResponse);
    
    List<String> availableApis = [];
    if (apiListResult is List && apiListResult.isNotEmpty && apiListResult[0] is List) {
      availableApis = (apiListResult[0] as List).cast<String>();
      print('Available APIs: ${availableApis.length} methods');
    }
    
    // 3. 如果支持 startRecMode，启动录制模式
    if (availableApis.contains('startRecMode')) {
      try {
        final recModeResponse = await send('startRecMode');
        print('Recording mode started');
      } catch (e) {
        print('Failed to start recording mode: $e');
        // 不抛出异常，因为某些相机可能已经在录制模式
      }
    }
  }

  /// 获取结果数据
  dynamic getResult(Map<String, dynamic> response) {
    return response['result'];
  }

  /// 获取单个结果值
  T getSingleResult<T>(Map<String, dynamic> response, [int index = 0]) {
    final result = getResult(response);
    if (result is List && result.isNotEmpty) {
      return result[index] as T;
    }
    throw ParseException('Invalid response format');
  }
}

