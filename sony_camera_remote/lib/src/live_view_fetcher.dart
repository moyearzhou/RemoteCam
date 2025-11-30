import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'exceptions/camera_exceptions.dart';
import 'models/camera_models.dart';

/// 实时预览流获取器
class LiveViewFetcher {
  http.Client? _client;
  Stream<List<int>>? _stream;
  StreamSubscription<List<int>>? _subscription;
  final _frameController = StreamController<CameraFrame>.broadcast();
  
  bool _closed = false;
  final List<int> _buffer = [];
  
  int _connectionTimeout = 1000;

  void setConnectionTimeout(int timeout) {
    _connectionTimeout = timeout;
  }

  /// 获取帧数据流
  Stream<CameraFrame> get frames => _frameController.stream;

  /// 连接到实时预览流
  Future<void> connect(String url) async {
    if (_closed) {
      throw LiveViewDisconnectedException();
    }

    try {
      _client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      
      final streamedResponse = await _client!
          .send(request)
          .timeout(Duration(milliseconds: _connectionTimeout));

      if (streamedResponse.statusCode != 200) {
        throw CameraException(
          'Failed to connect to live view: ${streamedResponse.statusCode}'
        );
      }

      _stream = streamedResponse.stream;
      _subscription = _stream!.listen(
        _onData,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: false,
      );
    } on TimeoutException {
      throw CameraException('Live view connection timeout');
    } catch (e) {
      throw CameraException('Failed to connect to live view', e);
    }
  }

  void _onData(List<int> chunk) {
    if (_closed) return;

    _buffer.addAll(chunk);

    // 持续解析帧
    while (_buffer.length >= 8) {
      try {
        final frame = _parseFrame();
        if (frame != null) {
          _frameController.add(frame);
        } else {
          break; // 数据不足，等待更多数据
        }
      } catch (e) {
        if (e is ParseException) {
          // 解析错误，尝试跳过一些字节并继续
          if (_buffer.isNotEmpty) {
            _buffer.removeAt(0);
          }
        } else {
          _frameController.addError(e);
          break;
        }
      }
    }
  }

  CameraFrame? _parseFrame() {
    if (_buffer.length < 8) return null;

    // 读取通用头 (8 字节)
    final startByte = _buffer[0];
    if (startByte != 0xFF) {
      throw ParseException('Illegal start byte: 0x${startByte.toRadixString(16)}');
    }

    final payloadType = _buffer[1];
    if (payloadType != 0x01) {
      throw ParseException('Illegal payload type: 0x${payloadType.toRadixString(16)}');
    }

    final seqNumber = (_buffer[2] << 8) | _buffer[3];
    final timestamp = (_buffer[4] << 24) | (_buffer[5] << 16) | 
                     (_buffer[6] << 8) | _buffer[7];

    // 检查是否有足够的数据读取 payload 头
    if (_buffer.length < 136) return null; // 8 + 128

    // 读取 Payload 头 (128 字节)
    final startCode = (_buffer[8] << 24) | (_buffer[9] << 16) | 
                      (_buffer[10] << 8) | _buffer[11];
    
    if (startCode != 0x24356879) {
      throw ParseException('Illegal start code: 0x${startCode.toRadixString(16)}');
    }

    final dataSize = (_buffer[12] << 16) | (_buffer[13] << 8) | _buffer[14];
    final paddingSize = _buffer[15];

    // 检查是否有足够的数据
    final totalSize = 136 + dataSize + paddingSize;
    if (_buffer.length < totalSize) return null;

    // 提取 JPEG 数据
    final jpegData = Uint8List.fromList(
      _buffer.sublist(136, 136 + dataSize)
    );

    // 移除已处理的数据
    _buffer.removeRange(0, totalSize);

    return CameraFrame(
      data: jpegData,
      size: dataSize,
      seqNumber: seqNumber,
      timestamp: timestamp,
    );
  }

  void _onError(Object error) {
    if (!_closed) {
      _frameController.addError(error);
    }
  }

  void _onDone() {
    if (!_closed) {
      disconnect();
    }
  }

  /// 断开连接
  Future<void> disconnect() async {
    _closed = true;
    await _subscription?.cancel();
    _client?.close();
    await _frameController.close();
    _buffer.clear();
  }
}

