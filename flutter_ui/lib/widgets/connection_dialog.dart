import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ConnectionDialog extends StatelessWidget {
  final VoidCallback onReconnect;
  final VoidCallback onWifiSettings;

  const ConnectionDialog({
    super.key,
    required this.onReconnect,
    required this.onWifiSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.85),
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(40),
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xff181818),
            // border: Border.all(
            //   color: Colors.white.withOpacity(0.2),
            //   width: 1,
            // ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_outlined,
                size: 48,
                color: Colors.white.withOpacity(0.5),
              ),
              const SizedBox(height: 24),
              const Text(
                '连接失败',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '无法连接到相机，请检查WiFi连接',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildButton(
                    context,
                    'WiFi设置',
                    Icons.settings_outlined,
                    onWifiSettings,
                  ),
                  const SizedBox(width: 36),
                  _buildButton(
                    context,
                    '重新连接',
                    Icons.refresh_outlined,
                    onReconnect,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          // 触觉反馈
          HapticFeedback.lightImpact();
          onPressed();
        },
        borderRadius: BorderRadius.circular(4),
        splashColor: Colors.white.withOpacity(0.1),
        highlightColor: Colors.white.withOpacity(0.05),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          // decoration: BoxDecoration(
          //   border: Border.all(
          //     color: Colors.white.withOpacity(0.2),
          //     width: 1,
          //   ),
          //   borderRadius: BorderRadius.circular(4),
          // ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white.withOpacity(0.9),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

