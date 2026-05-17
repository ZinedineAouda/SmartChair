import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/connection_provider.dart';
import '../providers/sensor_provider.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';
import '../l10n/app_translations.dart';
import '../providers/settings_provider.dart';
import 'settings_screen.dart';

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final TextEditingController _ipController = TextEditingController(text: "192.168.4.1");

  void _handleConnect(BuildContext context, {bool isDemo = false}) async {
    final connProv = Provider.of<ConnectionProvider>(context, listen: false);
    final sensorProv = Provider.of<SensorProvider>(context, listen: false);
    
    await connProv.connect(url: "ws://${_ipController.text}:81", demo: isDemo);
    
    if (connProv.status == ConnectionStatus.connected) {
      // Attach sensor provider to the new stream
      sensorProv.attachToStream(connProv.dataStream);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MainScreen()),
        );
      }
    } else if (connProv.status == ConnectionStatus.error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(connProv.errorMessage ?? "Connection Failed"),
            backgroundColor: AppTheme.badgeRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTranslations.of(context);
    final settings = Provider.of<SettingsProvider>(context);
    final connProv = Provider.of<ConnectionProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined, color: AppTheme.secondarySlate),
          ),
          const SizedBox(width: 8),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.backgroundLight, AppTheme.backgroundLight],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.cardWhite,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.ambientShadow,
                  ),
                  child: const Icon(
                    Icons.chair_rounded,
                    size: 64,
                    color: AppTheme.primaryTeal,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  t.get('app_title'),
                  style: Theme.of(context).textTheme.displayLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  t.get('pediatric_monitor'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.secondarySlate,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 64),
                Container(
                  decoration: BoxDecoration(
                    boxShadow: AppTheme.ambientShadow,
                  ),
                  child: TextField(
                    controller: _ipController,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    decoration: InputDecoration(
                      hintText: t.get('enter_ip'),
                      prefixIcon: const Icon(Icons.wifi, color: AppTheme.primaryTeal),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (connProv.isConnecting || connProv.status == ConnectionStatus.validating) ? null : () => _handleConnect(context),
                    child: (connProv.isConnecting || connProv.status == ConnectionStatus.validating)
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.backgroundLight)),
                            const SizedBox(width: 12),
                            Text(connProv.status == ConnectionStatus.validating ? "Validating..." : "Connecting..."),
                          ],
                        )
                      : Text(t.get('connect_chair'), style: const TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _handleConnect(context, isDemo: true),
                    child: Text(t.get('try_demo'), style: const TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 48),
                Text(
                  t.get('wifi_warning'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}