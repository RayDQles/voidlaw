import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_configuration.dart';

class SettingsPanel extends StatelessWidget {
  final double bottomPadding;

  const SettingsPanel({super.key, required this.bottomPadding});

  @override
  Widget build(BuildContext context) {
    final appSettings = Provider.of<AppSettings>(context);
    return Container(
      decoration: BoxDecoration(
        color: appSettings.isDarkMode ? Colors.grey[800] : Colors.white,
        boxShadow: [
          BoxShadow(color: const Color.fromRGBO(0, 0, 0, 0.2), blurRadius: 8, offset: const Offset(0, -2))
        ],
      ),
      padding: EdgeInsets.only(bottom: bottomPadding, left: 16, right: 16, top: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                '字号: ${appSettings.fontSize.round()}px',
                style: TextStyle(fontSize: appSettings.fontSize, color: appSettings.isDarkMode ? Colors.white : Colors.black),
              ),
              Expanded(
                child: Slider(
                  value: appSettings.fontSize,
                  min: 12,
                  max: 24,
                  divisions: 12,
                  label: appSettings.fontSize.round().toString(),
                  onChanged: appSettings.setFontSize,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '夜间模式',
                style: TextStyle(fontSize: appSettings.fontSize, color: appSettings.isDarkMode ? Colors.white : Colors.black),
              ),
              const Spacer(),
              Switch(
                value: appSettings.isDarkMode,
                onChanged: (_) => appSettings.toggleDarkMode(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
