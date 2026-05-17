import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/connection_provider.dart';
import '../theme/app_theme.dart';

class SolutionsScreen extends StatefulWidget {
  const SolutionsScreen({super.key});

  @override
  State<SolutionsScreen> createState() => _SolutionsScreenState();
}

class _SolutionsScreenState extends State<SolutionsScreen> {
  bool _isBuzzing = false;

  void _sendBuzzerCommand(bool state) {
    final connProv = Provider.of<ConnectionProvider>(context, listen: false);
    if (connProv.isConnected) {
      connProv.sendMessage(state ? "BUZZ:1" : "BUZZ:0");
      setState(() {
        _isBuzzing = state;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Chair is not connected!")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final connProv = Provider.of<ConnectionProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Buzzer Control', style: Theme.of(context).textTheme.headlineMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isBuzzing ? Icons.notifications_active : Icons.notifications_off,
              size: 100,
              color: _isBuzzing ? AppTheme.badgeOrange : Colors.grey,
            ),
            const SizedBox(height: 40),
            GestureDetector(
              onTapDown: (_) => _sendBuzzerCommand(true),
              onTapUp: (_) => _sendBuzzerCommand(false),
              onTapCancel: () => _sendBuzzerCommand(false),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: _isBuzzing ? AppTheme.badgeOrange : AppTheme.primaryTeal,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_isBuzzing ? AppTheme.badgeOrange : AppTheme.primaryTeal).withValues(alpha: 0.4),
                      blurRadius: _isBuzzing ? 40 : 20,
                      spreadRadius: _isBuzzing ? 10 : 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    connProv.isConnected ? 'HOLD TO\nBUZZ' : 'DISCONNECTED',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text(
              'Press and hold the button to activate\nthe buzzer on the SmartChair.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.secondarySlate.withValues(alpha: 0.6),
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}