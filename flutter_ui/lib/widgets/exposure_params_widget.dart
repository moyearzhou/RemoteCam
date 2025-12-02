import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/camera_service.dart';

class ExposureParamsWidget extends StatefulWidget {
  final CameraService cameraService;

  const ExposureParamsWidget({
    super.key,
    required this.cameraService,
  });

  @override
  State<ExposureParamsWidget> createState() => _ExposureParamsWidgetState();
}

class _ExposureParamsWidgetState extends State<ExposureParamsWidget> {
  String? _selectedParam;
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
      child: Column(
        children: [
          // 参数调节区域
          if (_selectedParam != null) ...[
            _buildParamAdjuster(),
            const SizedBox(height: 20),
          ],
          
          // 参数选择行
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildParamItem(
                'ISO',
                widget.cameraService.isoValue,
                isSelected: _selectedParam == 'ISO',
                onTap: () => _onSelectIso(context),
              ),
              _buildParamItem(
                'S',
                widget.cameraService.shutterValue,
                isSelected: _selectedParam == 'SHUTTER',
                onTap: () => _onSelectShutter(context),
              ),
              _buildParamItem(
                'F',
                widget.cameraService.apertureValue,
                prefix: 'f ',
                isSelected: _selectedParam == 'APERTURE',
                onTap: () => _onSelectAperture(context),
              ),
              _buildParamItem(
                'EV',
                widget.cameraService.evValue,
                isSelected: _selectedParam == 'EV',
                onTap: () => _onSelectEv(context),
              ),
              _buildParamItem(
                'WB',
                widget.cameraService.wbValue,
                isSelected: _selectedParam == 'WB',
                onTap: () => _onSelectWb(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  /// 构建参数调节器
  Widget _buildParamAdjuster() {
    switch (_selectedParam) {
      case 'ISO':
        return _buildHorizontalSelector(
          values: widget.cameraService.availableIso,
          currentValue: widget.cameraService.isoValue,
          onChanged: (value) async {
            await widget.cameraService.api.setIsoSpeedRate(value);
            widget.cameraService.isoValue.value = value;
          },
        );
      case 'SHUTTER':
        return _buildHorizontalSelector(
          values: widget.cameraService.availableShutterSpeeds,
          currentValue: widget.cameraService.shutterValue,
          onChanged: (value) async {
            await widget.cameraService.api.setShutterSpeed(value);
            widget.cameraService.shutterValue.value = value;
          },
        );
      case 'APERTURE':
        return _buildHorizontalSelector(
          values: widget.cameraService.availableApertures,
          currentValue: widget.cameraService.apertureValue,
          onChanged: (value) async {
            await widget.cameraService.api.setFNumber(value);
            widget.cameraService.apertureValue.value = value;
          },
          prefix: 'f ',
        );
      case 'EV':
        return _buildEvAdjuster();
      case 'WB':
        return _buildWbSelector();
      default:
        return const SizedBox.shrink();
    }
  }
  
  /// 构建水平滚动选择器（类似刻度尺）
  Widget _buildHorizontalSelector({
    required ValueNotifier<List<String>> values,
    required ValueNotifier<String> currentValue,
    required Function(String) onChanged,
    String prefix = '',
  }) {
    return ValueListenableBuilder<List<String>>(
      valueListenable: values,
      builder: (context, valueList, child) {
        if (valueList.isEmpty) {
          return const Center(
            child: Text(
              '加载中...',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          );
        }
        
        return ValueListenableBuilder<String>(
          valueListenable: currentValue,
          builder: (context, current, child) {
            final currentIndex = valueList.indexOf(current);
            
            return Container(
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 中心指示器
                  Container(
                    width: 2,
                    height: 56,
                    color: Colors.white,
                  ),
                  
                  // 滚动列表
                  ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: valueList.length,
                    controller: ScrollController(
                      initialScrollOffset: currentIndex >= 0 
                        ? currentIndex * 60.0 - MediaQuery.of(context).size.width / 2 + 30
                        : 0,
                    ),
                    itemBuilder: (context, index) {
                      final value = valueList[index];
                      final isSelected = value == current;
                      
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          onChanged(value);
                        },
                        child: Container(
                          width: 60,
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: isSelected ? 20 : 16,
                                width: 1,
                                color: Colors.white.withOpacity(
                                  isSelected ? 1.0 : 0.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '$prefix$value',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(
                                    isSelected ? 1.0 : 0.5,
                                  ),
                                  fontSize: isSelected ? 14 : 12,
                                  fontWeight: isSelected 
                                    ? FontWeight.w400 
                                    : FontWeight.w300,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
  
  /// 构建EV调节器
  Widget _buildEvAdjuster() {
    return ValueListenableBuilder<String>(
      valueListenable: widget.cameraService.evValue,
      builder: (context, evStr, child) {
        final currentEv = double.tryParse(evStr) ?? 0.0;
        
        return Container(
          height: 80,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                evStr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(height: 12),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 8,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 16,
                  ),
                  activeTrackColor: Colors.white,
                  inactiveTrackColor: Colors.white.withOpacity(0.2),
                  thumbColor: Colors.white,
                  overlayColor: Colors.white.withOpacity(0.2),
                ),
                child: Slider(
                  value: currentEv,
                  min: -3.0,
                  max: 3.0,
                  divisions: 60,
                  onChanged: (value) async {
                    await widget.cameraService.setExposureCompensation(value);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  /// 构建白平衡选择器
  Widget _buildWbSelector() {
    return ValueListenableBuilder(
      valueListenable: widget.cameraService.availableWhiteBalances,
      builder: (context, wbList, child) {
        if (wbList.isEmpty) {
          return const Center(
            child: Text(
              '加载中...',
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          );
        }
        
        return Container(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: wbList.length,
            itemBuilder: (context, index) {
              final wb = wbList[index];
              final isSelected = wb.whiteBalanceMode == 
                widget.cameraService.wbValue.value;
              
              return GestureDetector(
                onTap: () async {
                  HapticFeedback.lightImpact();
                  await widget.cameraService.api.setWhiteBalance(
                    wb.whiteBalanceMode ?? '',
                    wb.colorTemperature ?? -1,
                  );
                  widget.cameraService.wbValue.value = wb.whiteBalanceMode ?? '';
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  child: Text(
                    _formatWbName(wb.whiteBalanceMode ?? ''),
                    style: TextStyle(
                      color: Colors.white.withOpacity(
                        isSelected ? 1.0 : 0.5,
                      ),
                      fontSize: isSelected ? 14 : 12,
                      fontWeight: isSelected 
                        ? FontWeight.w400 
                        : FontWeight.w300,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
  
  /// 格式化白平衡名称（简化显示）
  String _formatWbName(String name) {
    if (name.contains('Auto')) return 'Auto';
    if (name.contains('Daylight')) return 'Daylight';
    if (name.contains('Shade')) return 'Shade';
    if (name.contains('Cloudy')) return 'Cloudy';
    if (name.contains('Incandescent')) return 'Tungsten';
    if (name.contains('Fluorescent')) {
      if (name.contains('Warm White')) return 'FL Warm';
      if (name.contains('Cool White')) return 'FL Cool';
      if (name.contains('Day White')) return 'FL Day';
      if (name.contains('Daylight')) return 'FL Light';
      return 'Fluor';
    }
    if (name.contains('Flash')) return 'Flash';
    if (name.contains('Underwater')) return 'UW Auto';
    if (name.contains('Color Temperature')) return 'CT';
    if (name.contains('Custom 1')) return 'C1';
    if (name.contains('Custom 2')) return 'C2';
    return name;
  }

  Widget _buildParamItem(
    String label,
    ValueNotifier<String> valueNotifier, {
    String prefix = '',
    bool isSelected = false,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            if (onTap != null) onTap();
          },
          borderRadius: BorderRadius.circular(4),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            decoration: BoxDecoration(
              border: isSelected 
                ? Border(
                    bottom: BorderSide(
                      color: Colors.white,
                      width: 2,
                    ),
                  )
                : Border(
                bottom: BorderSide(
                  color: Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ValueListenableBuilder<String>(
                  valueListenable: valueNotifier,
                  builder: (context, value, child) {
                    return Text(
                      '$prefix$value',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(isSelected ? 1.0 : 0.7),
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w400 : FontWeight.w300,
                        letterSpacing: 0.5,
                        height: 1.2,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withOpacity(isSelected ? 0.8 : 0.5),
                    fontSize: 10,
                    fontWeight: FontWeight.w300,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onSelectIso(BuildContext context) {
    setState(() {
      _selectedParam = _selectedParam == 'ISO' ? null : 'ISO';
    });
  }

  void _onSelectShutter(BuildContext context) {
    setState(() {
      _selectedParam = _selectedParam == 'SHUTTER' ? null : 'SHUTTER';
    });
  }

  void _onSelectAperture(BuildContext context) {
    setState(() {
      _selectedParam = _selectedParam == 'APERTURE' ? null : 'APERTURE';
    });
  }

  void _onSelectEv(BuildContext context) {
    setState(() {
      _selectedParam = _selectedParam == 'EV' ? null : 'EV';
    });
  }

  void _onSelectWb(BuildContext context) {
    setState(() {
      _selectedParam = _selectedParam == 'WB' ? null : 'WB';
    });
  }
}

