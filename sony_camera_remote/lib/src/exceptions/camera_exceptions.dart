/// Sony Camera Remote API 异常基类
class CameraException implements Exception {
  final String message;
  final dynamic cause;

  CameraException(this.message, [this.cause]);

  @override
  String toString() => 'CameraException: $message${cause != null ? ' (Caused by: $cause)' : ''}';
}

/// RPC 请求异常
class RpcException extends CameraException {
  final int? errorCode;

  RpcException(String message, [this.errorCode, dynamic cause]) 
      : super(message, cause);

  @override
  String toString() => 'RpcException: $message${errorCode != null ? ' (Code: $errorCode)' : ''}';
}

/// 解析异常
class ParseException extends CameraException {
  ParseException(String message, [dynamic cause]) : super(message, cause);
}

/// 实时预览断开异常
class LiveViewDisconnectedException extends CameraException {
  LiveViewDisconnectedException() : super('Live view disconnected');
}

/// 连接超时异常
class TimeoutException extends CameraException {
  TimeoutException(String message) : super(message);
}

/// 设备未找到异常
class DeviceNotFoundException extends CameraException {
  DeviceNotFoundException([String message = 'Camera device not found']) 
      : super(message);
}

