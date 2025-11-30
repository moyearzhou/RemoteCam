import 'dart:async';
import 'package:flutter/cupertino.dart';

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
    
    if (result is List && result.isNotEmpty && result[0] is List) {
      return (result[0] as List).cast<String>();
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
    
    if (result is List && result.isNotEmpty && result[0] is List) {
      return (result[0] as List).cast<String>();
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
    
    if (result is List && result.isNotEmpty && result[0] is List) {
      return (result[0] as List).cast<String>();
    }
    
    return [];
  }

  // ==================== 曝光补偿 ====================

  /// 获取曝光补偿
  Future<String> getExposureCompensation() async {
    _ensureInitialized();
    
    final response = await _rpcClient!.send('getExposureCompensation');
    return _rpcClient!.getSingleResult<String>(response);
  }

  /// 设置曝光补偿
  Future<void> setExposureCompensation(double value) async {
    _ensureInitialized();
    // 注意：参数是 float/double
    await _rpcClient!.send('setExposureCompensation', [value]);
  }

  // ==================== 白平衡 ====================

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
        return WhiteBalance(mode, temp);
      } else if (wbData is List && wbData.length >= 2) {
        // 有些相机返回数组格式 [mode, colorTemperature]
        final mode = wbData[0] as String? ?? '';
        final temp = wbData[1] as int? ?? -1;
        return WhiteBalance(mode, temp);
      }
    }
    
    return WhiteBalance('Unknown', -1);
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
    
    final response = await _rpcClient!.send('getFocusMode');
    return _rpcClient!.getSingleResult<String>(response);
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

