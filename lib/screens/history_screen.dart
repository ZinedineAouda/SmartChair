import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/session_record.dart';
import '../providers/sensor_provider.dart';
import '../theme/app_theme.dart';
import 'session_detail_screen.dart';
import '../l10n/app_translations.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<SessionRecord>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    _historyFuture = Provider.of<SensorProvider>(context, listen: false).getHistory();
  }

  Color _getStressColor(double stress) {
    if (stress < 30) return AppTheme.badgeGreen;
    if (stress < 60) return AppTheme.badgeOrange;
    return AppTheme.badgeRed;
  }

  String _formatDuration(int seconds, AppTranslations t) {
    final d = Duration(seconds: seconds);
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60);
    return "${m}${t.get('minutes')} ${s}${t.get('seconds')}";
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTranslations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(t.get('history'), style: Theme.of(context).textTheme.headlineMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _loadHistory();
          });
        },
        child: FutureBuilder<List<SessionRecord>>(
          future: _historyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return _buildEmptyState(t);
            }

            final sessions = snapshot.data!;
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: sessions.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final session = sessions[index];
                return _buildSessionCard(session, t);
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppTranslations t) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history_toggle_off_rounded, size: 80, color: AppTheme.secondarySlate.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            t.get('no_history'),
            style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.5), fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(SessionRecord session, AppTranslations t) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SessionDetailScreen(session: session)),
          );
        },
        title: Text(
          session.childName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateFormat('MMM dd, yyyy • HH:mm').format(session.date),
              style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 12),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.timer_outlined, size: 14, color: AppTheme.secondarySlate.withValues(alpha: 0.6)),
                const SizedBox(width: 4),
                Text(_formatDuration(session.durationSec, t)),
                if (session.isDemo) ...[
                  const SizedBox(width: 12),
                  Text("(${t.get('demo_mode').split(' ').first})", 
                    style: const TextStyle(color: AppTheme.accentAmber, fontWeight: FontWeight.bold, fontSize: 10)),
                ]
              ],
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _getStressColor(session.stressIndex).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            "${t.get('stress_index')}: ${session.stressIndex.toStringAsFixed(0)}",
            style: TextStyle(
              color: _getStressColor(session.stressIndex),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}