import 'package:flutter/material.dart';
import '../services/camera_service.dart';

class ExposureParamsWidget extends StatelessWidget {
  final CameraService cameraService;

  const ExposureParamsWidget({
    super.key,
    required this.cameraService,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 第一行：ISO、快门、光圈
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildParamItem(
                'ISO',
                cameraService.isoValue,
                onTap: () => _showIsoDialog(context),
              ),
              _buildParamItem(
                '快门',
                cameraService.shutterValue,
              ),
              _buildParamItem(
                '光圈',
                cameraService.apertureValue,
                prefix: 'f/',
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 第二行：EV、白平衡、对焦
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildParamItem(
                'EV',
                cameraService.evValue,
                onTap: () => _showEvDialog(context),
              ),
              _buildParamItem(
                '白平衡',
                cameraService.wbValue,
              ),
              _buildParamItem(
                '对焦',
                cameraService.focusValue,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildParamItem(
    String label,
    ValueNotifier<String> valueNotifier, {
    String prefix = '',
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: onTap != null ? Colors.white12 : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            ValueListenableBuilder<String>(
              valueListenable: valueNotifier,
              builder: (context, value, child) {
                return Text(
                  '$prefix$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showIsoDialog(BuildContext context) async {
    await cameraService.fetchAvailableIso();
    
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ISO设置'),
        content: ValueListenableBuilder<String>(
          valueListenable: cameraService.isoValue,
          builder: (context, currentIso, child) {
            return ValueListenableBuilder<String>(
              valueListenable: cameraService.availableIso,
              builder: (context, availableIsos, child) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('当前ISO: $currentIso'),
                    const SizedBox(height: 8),
                    Text('可用ISO: $availableIsos'),
                  ],
                );
              },
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showEvDialog(BuildContext context) {
    double currentEv = 0.0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('曝光补偿'),
        content: StatefulBuilder(
          builder: (context, setState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('当前值: ${currentEv.toStringAsFixed(1)}'),
                Slider(
                  value: currentEv,
                  min: -3.0,
                  max: 3.0,
                  divisions: 60,
                  label: currentEv.toStringAsFixed(1),
                  onChanged: (value) {
                    setState(() {
                      currentEv = value;
                    });
                  },
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              cameraService.setExposureCompensation(currentEv);
              Navigator.pop(context);
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}

