import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';
import 'exceptions/camera_exceptions.dart';

/// 设备描述 - 解析相机的服务端点
class DeviceDescription {
  static const String camera = 'camera';
  static const String guide = 'guide';
  static const String system = 'system';
  static const String avContent = 'avContent';
  
  final Map<String, String> _services = {};
  int _connectionTimeout = 1000;

  void setConnectionTimeout(int timeout) {
    _connectionTimeout = timeout;
  }

  /// 获取指定服务的 URL
  String? getServiceUrl(String serviceType) {
    return _services[serviceType];
  }

  /// 从 URL 获取并解析设备描述
  Future<DeviceDescription> fetch(String url) async {
    try {
      final response = await http
          .get(Uri.parse(url))
          .timeout(Duration(milliseconds: _connectionTimeout));

      debugPrint('Device response: ${response.body}');

      if (response.statusCode != 200) {
        throw CameraException(
          'Failed to fetch device description: ${response.statusCode}'
        );
      }

      _parseXml(response.body);
      return this;
    } on TimeoutException {
      throw CameraException('Device description fetch timeout');
    } catch (e) {
      throw CameraException('Failed to fetch device description', e);
    }
  }

  void _parseXml(String xmlContent) {
    try {
      debugPrint('=== Parsing Device Description XML ===');
      final document = XmlDocument.parse(xmlContent);
      
      // 查找所有元素（递归），匹配本地名称（忽略命名空间）
      final allElements = document.descendants.whereType<XmlElement>();
      
      // 查找所有名称为 X_ScalarWebAPI_Service 的元素（不管命名空间）
      final serviceElements = allElements.where((element) => 
        element.localName == 'X_ScalarWebAPI_Service' ||
        element.name.local == 'X_ScalarWebAPI_Service'
      ).toList();
      
      debugPrint('Found ${serviceElements.length} X_ScalarWebAPI_Service elements');
      
      for (final service in serviceElements) {
        // 获取服务类型（查找本地名称）
        final serviceTypeElement = service.descendants
            .whereType<XmlElement>()
            .firstWhere(
              (e) => e.localName == 'X_ScalarWebAPI_ServiceType',
              orElse: () => XmlElement(XmlName('')),
            );
        
        final serviceType = serviceTypeElement.innerText.trim();
        
        // 获取 Action List URL
        final actionListUrlElement = service.descendants
            .whereType<XmlElement>()
            .firstWhere(
              (e) => e.localName == 'X_ScalarWebAPI_ActionList_URL',
              orElse: () => XmlElement(XmlName('')),
            );
        
        final actionListUrl = actionListUrlElement.innerText.trim();
        
        debugPrint('Service found:');
        debugPrint('  serviceType: $serviceType');
        debugPrint('  actionListUrl: $actionListUrl');
        
        if (serviceType.isNotEmpty && actionListUrl.isNotEmpty) {
          // 服务类型直接就是服务名称（camera, guide, system, accessControl）
          // 需要在 URL 后面添加服务类型（如果 URL 不是以服务类型结尾）
          var finalUrl = actionListUrl;
          if (!finalUrl.endsWith('/$serviceType')) {
            finalUrl = '$finalUrl/$serviceType';
          }
          
          _services[serviceType] = finalUrl;
          debugPrint('  ✓ Added to services map: $serviceType -> $finalUrl');
        }
      }
      
      debugPrint('Final services map: $_services');
      debugPrint('=====================================');
    } catch (e, stackTrace) {
      debugPrint('XML parse error: $e');
      debugPrint('Stack trace: $stackTrace');
      throw ParseException('Failed to parse device description XML', e);
    }
  }

  @override
  String toString() {
    return 'DeviceDescription{services: $_services}';
  }
}

