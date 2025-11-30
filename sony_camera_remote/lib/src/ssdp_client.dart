import 'dart:async';
import 'dart:io';
import 'exceptions/camera_exceptions.dart';

/// SSDP 客户端 - 用于发现网络上的 Sony 相机设备
class SsdpClient {
  static const String _ssdpAddress = '239.255.255.250';
  static const int _ssdpPort = 1900;
  static const String _ssdpSearchTarget = 'urn:schemas-sony-com:service:ScalarWebAPI:1';
  
  int _searchTimeout = 8000; // 默认 8 秒超时

  void setSearchTimeout(int timeout) {
    _searchTimeout = timeout;
  }

  /// 搜索并返回设备描述 URL
  Future<String> getDeviceDescriptionUrl() async {
    final multicastAddress = InternetAddress(_ssdpAddress);
    
    // 创建 UDP socket
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    
    try {
      // 启用广播
      socket.broadcastEnabled = true;
      
      // 构建 SSDP M-SEARCH 消息
      final searchMessage = _buildSearchMessage();
      final data = searchMessage.codeUnits;
      
      // 发送搜索请求
      socket.send(data, multicastAddress, _ssdpPort);
      
      // 等待响应
      final completer = Completer<String>();
      Timer? timeoutTimer;
      
      timeoutTimer = Timer(Duration(milliseconds: _searchTimeout), () {
        if (!completer.isCompleted) {
          socket.close();
          completer.completeError(
            DeviceNotFoundException('No camera device found within timeout')
          );
        }
      });
      
      socket.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final datagram = socket.receive();
          if (datagram != null) {
            final response = String.fromCharCodes(datagram.data);
            
            // 解析响应，查找 LOCATION 头
            final location = _parseLocation(response);
            if (location != null && !completer.isCompleted) {
              timeoutTimer?.cancel();
              socket.close();
              completer.complete(location);
            }
          }
        }
      });
      
      return await completer.future;
    } catch (e) {
      socket.close();
      rethrow;
    }
  }

  String _buildSearchMessage() {
    return 'M-SEARCH * HTTP/1.1\r\n'
        'HOST: $_ssdpAddress:$_ssdpPort\r\n'
        'MAN: "ssdp:discover"\r\n'
        'MX: ${(_searchTimeout / 1000).floor()}\r\n'
        'ST: $_ssdpSearchTarget\r\n'
        '\r\n';
  }

  String? _parseLocation(String response) {
    final lines = response.split('\r\n');
    for (final line in lines) {
      if (line.toUpperCase().startsWith('LOCATION:')) {
        return line.substring('LOCATION:'.length).trim();
      }
    }
    return null;
  }
}

