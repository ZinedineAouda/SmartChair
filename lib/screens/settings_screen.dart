import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../l10n/app_translations.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final t = AppTranslations.of(context);
    final isAr = settings.locale.languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(
          t.get('settings'),
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSectionHeader(t.get('movement_analysis')),
          _buildSettingCard(
            child: Column(
              children: [
                _buildSliderSetting(
                  title: t.get('sensitivity'),
                  subtitle: "Min hits to detect movement",
                  value: settings.movementSensitivity,
                  min: 1,
                  max: 100,
                  label: settings.movementSensitivity.toInt().toString(),
                  onChanged: (v) => settings.setMovementSensitivity(v),
                ),
                const Divider(height: 32),
                _buildSliderSetting(
                  title: t.get('abnormal_threshold'),
                  subtitle: "Min hits to flag as abnormal",
                  value: settings.abnormalThreshold,
                  min: 10,
                  max: 500,
                  label: settings.abnormalThreshold.toInt().toString(),
                  onChanged: (v) => settings.setAbnormalThreshold(v),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          _buildSectionHeader("DETECTION WINDOW"),
          _buildSettingCard(
            child: _buildSliderSetting(
              title: "Window T",
              subtitle: "Time window for counting vibrations",
              value: settings.windowT.toDouble(),
              min: 100,
              max: 2000,
              divisions: 19,
              label: "${settings.windowT}ms",
              onChanged: (v) => settings.setWindowT(v.toInt()),
            ),
          ),

          const SizedBox(height: 24),
          _buildSectionHeader(t.get('language')),
          _buildSettingCard(
            child: Row(
              children: [
                Expanded(
                  child: _buildLanguageOption(
                    context,
                    title: t.get('english'),
                    isSelected: !isAr,
                    onTap: () => settings.setLanguage('en'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildLanguageOption(
                    context,
                    title: t.get('arabic'),
                    isSelected: isAr,
                    onTap: () => settings.setLanguage('ar'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppTheme.secondarySlate.withValues(alpha: 0.6),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildSliderSetting({
    required String title,
    String? subtitle,
    required double value,
    required double min,
    required double max,
    int? divisions,
    String? label,
    required Function(double) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondarySlate,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.secondarySlate.withValues(alpha: 0.5),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              label ?? value.toInt().toString(),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryTeal,
                fontFamily: 'RobotoMono',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: AppTheme.primaryTeal,
            inactiveTrackColor: AppTheme.primaryTeal.withValues(alpha: 0.1),
            thumbColor: AppTheme.primaryTeal,
            overlayColor: AppTheme.primaryTeal.withValues(alpha: 0.1),
            trackHeight: 4,
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageOption(
    BuildContext context, {
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryTeal : Colors.transparent,
            width: 2,
          ),
          color: isSelected 
            ? AppTheme.primaryTeal.withValues(alpha: 0.05) 
            : AppTheme.backgroundLight.withValues(alpha: 0.5),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppTheme.primaryTeal : AppTheme.secondarySlate,
            ),
          ),
        ),
      ),
    );
  }
}
