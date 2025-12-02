import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:sony_camera_remote/utils/my_logger.dart';

import 'ssdp_client.dart';
import 'device_description.dart';
import 'rpc_client.dart';
import 'live_view_fetcher.dart';
import 'models/camera_models.dart';
import 'exceptions/camera_exceptions.dart';

/// Sony 相机远程 API - 主接口类
class CameraRemoteApi {
  RpcClient? _rpcClient;
  LiveViewFetcher? _liveViewFetcher;
  
  bool _isInitialized = false;
  String? _cameraServiceUrl;
  
  final _connectionStatusController = StreamController<bool>.broadcast();
  
  /// 连接状态流
  Stream<bool> get connectionStatus => _connectionStatusController.stream;
  
  /// 是否已初始化
  bool get isInitialized => _isInitialized;

  /// 搜索并连接到相机
  Future<void> connect({int searchTimeout = 8000, int connectionTimeout = 1000}) async {
    try {
      // 1. SSDP 设备发现
      final ssdpClient = SsdpClient();
      ssdpClient.setSearchTimeout(searchTimeout);
      final deviceUrl = await ssdpClient.getDeviceDescriptionUrl();

      debugPrint('SSDP: $deviceUrl');
      
      // 2. 获取设备描述
      final deviceDescription = DeviceDescription();
      deviceDescription.setConnectionTimeout(connectionTimeout);
      await deviceDescription.fetch(deviceUrl);


      debugPrint('获取相机服务 URL');

      // 3. 获取相机服务 URL
      _cameraServiceUrl = deviceDescription.getServiceUrl(DeviceDescription.camera);
      if (_cameraServiceUrl == null) {
        throw CameraException('Camera service not found in device description');
      }

      debugPrint('serviceUrl: $_cameraServiceUrl');
      
      // 4. 创建 RPC 客户端
      _rpcClient = RpcClient(_cameraServiceUrl!);
      _rpcClient!.setConnectionTimeout(connectionTimeout);

      debugPrint('RPC: sayHello');
      // 5. 握手
      await _rpcClient!.sayHello();

      debugPrint('RPC: sayHello finished');
      
      _isInitialized = true;
      _connectionStatusController.add(true);
    } catch (e) {
      _isInitialized = false;
      _connectionStatusController.add(false);
      rethrow;
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    await stopLiveView();
    _isInitialized = false;
    _rpcClient = null;
    _connectionStatusController.add(false);
  }

  void _ensureInitialized() {
    if (!_isInitialized || _rpcClient == null) {
      throw CameraException('Camera not connected');
    }
  }

  // ==================== 实时预览 ====================

  /// 开始实时预览
  Future<Stream<CameraFrame>> startLiveView() async {
    _ensureInitialized();
    
    // 请求实时预览 URL
    final response = await _rpcClient!.send('startLiveview');
    final liveViewUrl = _rpcClient!.getSingleResult<String>(response);
    
    // 创建实时预览获取器
    _liveViewFetcher = LiveViewFetcher();
    await _liveViewFetcher!.connect(liveViewUrl);
    
    return _liveViewFetcher!.frames;
  }

  /// 停止实时预览
  Future<void> stopLiveView() async {
    if (_liveViewFetcher != null) {
      await _liveViewFetcher!.disconnect();
      _liveViewFetcher = null;
    }
    
    if (_isInitialized) {
      try {
        await _rpcClient!.send('stopLiveview');
      } catch (e) {
        // 忽略错误
      }
    }
  }

  // ==================== 拍照 ====================

  /// 拍照
  Future<List<String>> takePicture() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('actTakePicture');
    final result = _rpcClient!.getResult(response);
    
    if (result is List && result.isNotEmpty && result[0] is List) {
      return (result[0] as List).cast<String>();
    }
    
    return [];
  }

  /// 半按快门（对焦）
  Future<void> halfPressShutter() async {
    _ensureInitialized();
    await _rpcClient!.send('actHalfPressShutter');
  }

  /// 释放快门
  Future<void> releaseShutter() async {
    _ensureInitialized();
    await _rpcClient!.send('cancelHalfPressShutter');
  }

  // ==================== 自拍定时器 ====================

  /// 设置自拍定时器
  Future<void> setSelfTimer(int seconds) async {
    _ensureInitialized();
    await _rpcClient!.send('setSelfTimer', [seconds]);
  }

  /// 获取可用的自拍定时器选项
  Future<List<int>> getAvailableSelfTimer() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getAvailableSelfTimer');
    final result = _rpcClient!.getSingleResult<List>(response);
    
    return result.cast<int>();
  }

  // ==================== ISO ====================

  /// 获取当前 ISO
  Future<String> getIsoSpeedRate() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getIsoSpeedRate');
    return _rpcClient!.getSingleResult<String>(response);
  }

  /// 设置 ISO
  Future<void> setIsoSpeedRate(String iso) async {
    _ensureInitialized();
    await _rpcClient!.send('setIsoSpeedRate', [iso]);
  }

  /// 获取可用的 ISO 值
  Future<List<String>> getAvailableIsoSpeedRate() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getAvailableIsoSpeedRate');
    final result = _rpcClient!.getResult(response);

    // 返回的response: {id: 10, result: [AUTO, [128000, 160000, 204800, AUTO, 50, 64, 80, 100, 125, 160, 200, 250, 320, 400, 500, 640, 800, 1000, 1250, 1600, 2000, 2500, 3200, 4000, 5000, 6400, 8000, 10000, 12800, 16000, 20000, 25600, 32000, 40000, 51200, 64000, 80000, 102400]]}
    // result 格式: [currentValue, [availableValues]]
    // ISO 值需要转换：数字类型的值表示 ISO*1000，如 128000 表示 ISO 128

    if (result is List && result.length > 1 && result[1] is List) {
      final availableValues = result[1] as List;
      return availableValues.map((value) {
        if (value is String) {
          return value; // 保持字符串值（如 "AUTO"）
        } else if (value is int) {
          // 将数字转换为实际 ISO 值
          return value.toString();
        }
        return value.toString();
      }).toList();
    }
    
    return [];
  }

  // ==================== 快门速度 ====================

  /// 获取快门速度
  Future<String> getShutterSpeed() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getShutterSpeed');
    return _rpcClient!.getSingleResult<String>(response);
  }

  /// 设置快门速度
  Future<void> setShutterSpeed(String speed) async {
    _ensureInitialized();
    await _rpcClient!.send('setShutterSpeed', [speed]);
  }

  /// 获取可用的快门速度
  Future<List<String>> getAvailableShutterSpeed() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getAvailableShutterSpeed');
    final result = _rpcClient!.getResult(response);

    // [当前快门速度, [可用快门速度...]]
    // result: [1/125, [30", 25", 20", 15", 13", 10", 8", 6", 5", 4", 3.2", 2.5", 2", 1.6", 1.3", 1", 0.8", 0.6", 0.5", 0.4", 1/3, 1/4, 1/5, 1/6, 1/8, 1/10, 1/13, 1/15, 1/20, 1/25, 1/30, 1/40, 1/50, 1/60, 1/80, 1/100, 1/125, 1/160, 1/200, 1/250, 1/320, 1/400, 1/500, 1/640, 1/800, 1/1000, 1/1250, 1/1600, 1/2000, 1/2500, 1/3200, 1/4000]]
    // debugLog("getAvailableShutterSpeed result: $result");

    if (result is List && result.length > 1 && result[1] is List) {
      final availableValues = result[1] as List;
      return availableValues.map((value) {
        if (value is String) {
          return value; // 保持字符串值（如 "AUTO"）
        } else if (value is int) {
          // 将数字转换为实际 ISO 值
          return value.toString();
        }
        return value.toString();
      }).toList();
    }
    
    return [];
  }

  // ==================== 光圈 ====================

  /// 获取光圈值
  Future<String> getFNumber() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getFNumber');
    return _rpcClient!.getSingleResult<String>(response);
  }

  /// 设置光圈值
  Future<void> setFNumber(String fNumber) async {
    _ensureInitialized();
    await _rpcClient!.send('setFNumber', [fNumber]);
  }

  /// 获取可用的光圈值
  Future<List<String>> getAvailableFNumber() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getAvailableFNumber');
    final result = _rpcClient!.getResult(response);
    // result格式: [6.3, [3.5, 4.0, 4.5, 5.0, 5.6, 6.3, 6.4, 7.1, 8.0, 9.0, 10, 11, 13, 14, 16, 18, 20, 22]]
    // debugLog("getAvailableFNumber result: $result");

    if (result is List && result.length > 1) {
      final availableValues = result[1] as List;

      return availableValues.map((value) {
        if (value is String) {
          return value; // 保持字符串值
        } else if (value is int) {
          // 将数字转换为实际 ISO 值
          return value.toString();
        }
        return value.toString();
      }).toList();
    }
    return [];
  }

  // ==================== 曝光补偿 ====================
  /// 获取所有的曝光补偿
  Future<List<String>> getAvailableExposureCompensation() async {
    _ensureInitialized();

    // response格式: {id: 11, result: [[15], [-15], [1]]}
    final response = await _rpcClient!.send('getAvailableExposureCompensation');
    final result = _rpcClient!.getResult(response);

    // debugLog("getAvailableExposureCompensation response: $response");

    if (result is List && result.length > 1) {
      return result.map((value) {
        if (value is String) {
          return value; // 保持字符串值
        } else if (value is int) {
          // 将数字转换为实际 ISO 值
          return value.toString();
        }
        return value.toString();
      }).toList();
    }

    return [];

  }

  /// 获取曝光补偿
  Future<String> getExposureCompensation() async {
    _ensureInitialized();
    // response格式：{id: 7, result: [0]}
    final response = await _rpcClient!.send('getExposureCompensation');
    final result = _rpcClient!.getSingleResult(response);
    // debugLog("getExposureCompensation: $result");
    return result.toString();
  }

  /// 设置曝光补偿
  Future<void> setExposureCompensation(double value) async {
    _ensureInitialized();
    // 注意：参数是 float/double
    await _rpcClient!.send('setExposureCompensation', [value]);
  }

  // ==================== 白平衡 ====================

  /// 获取所有的白平衡
  Future<List<WhiteBalance>> getAvailableWhiteBalance() async {
    _ensureInitialized();

    // response格式: {id: 11, result: [[15], [-15], [1]]}
    final response = await _rpcClient!.send('getAvailableWhiteBalance');
    final result = _rpcClient!.getResult(response);

    // debugLog("getAvailableWhiteBalance result: $result");

    if (result is List && result.length > 1) {
      final availableValues = result[1] as List;
      return availableValues.map((value) {
        return WhiteBalance.fromJson(value);
      }).toList();
    }
    return [];
  }


  /// 获取白平衡
  Future<WhiteBalance> getWhiteBalance() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getWhiteBalance');
    final result = _rpcClient!.getResult(response);
    
    if (result is List && result.isNotEmpty) {
      final wbData = result[0];
      if (wbData is Map) {
        final mode = wbData['whiteBalanceMode'] as String? ?? '';
        final temp = wbData['colorTemperature'] as int? ?? -1;
        return WhiteBalance(whiteBalanceMode: mode, colorTemperature: temp);
      } else if (wbData is List && wbData.length >= 2) {
        // 有些相机返回数组格式 [mode, colorTemperature]
        final mode = wbData[0] as String? ?? '';
        final temp = wbData[1] as int? ?? -1;
        return WhiteBalance(whiteBalanceMode: mode, colorTemperature: temp);
      }
    }
    
    return WhiteBalance(whiteBalanceMode:'Unknown', colorTemperature: -1);
  }

  /// 设置白平衡
  Future<void> setWhiteBalance(String mode, [int colorTemperature = -1]) async {
    _ensureInitialized();
    
    final params = colorTemperature > 0
        ? [{'whiteBalanceMode': mode, 'colorTemperature': colorTemperature}]
        : [{'whiteBalanceMode': mode}];
    
    await _rpcClient!.send('setWhiteBalance', params);
  }

  // ==================== 对焦模式 ====================

  /// 获取对焦模式
  Future<String> getFocusMode() async {
    _ensureInitialized();

    var result = "";
    try {
      final response = await _rpcClient!.send('getFocusMode');

      debugLog("getFocusMode response: $response");
      result = _rpcClient!.getSingleResult(response);
    } catch (e) {
      debugLog("getFocusMode error: $e");
    }

    return result;
  }

  /// 设置对焦模式
  Future<void> setFocusMode(String mode) async {
    _ensureInitialized();
    await _rpcClient!.send('setFocusMode', [mode]);
  }

  // ==================== 变焦 ====================

  /// 开始变焦
  /// [direction] "in" 或 "out"
  /// [movement] "start", "stop", "1shot"
  Future<void> actZoom(String direction, String movement) async {
    _ensureInitialized();
    await _rpcClient!.send('actZoom', [direction, movement]);
  }

  /// 停止所有操作
  Future<void> stopActZoom() async {
    await actZoom('in', 'stop');
  }

  /// 销毁资源
  Future<void> dispose() async {
    await disconnect();
    await _connectionStatusController.close();
  }
}

