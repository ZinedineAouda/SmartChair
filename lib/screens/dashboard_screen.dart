import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/connection_provider.dart';
import '../providers/sensor_provider.dart';
import '../theme/app_theme.dart';
import '../models/session_record.dart';
import '../models/sensor_reading.dart';
import '../l10n/app_translations.dart';
import '../providers/settings_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  int _lastBpm = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connProv = Provider.of<ConnectionProvider>(context);
    final sensorProv = Provider.of<SensorProvider>(context);
    
    // Check if BPM changed to trigger pulse
    final currentBpm = sensorProv.latestReading?.heartRate ?? 0;
    if (currentBpm > 0 && currentBpm != _lastBpm) {
      _pulseController.forward(from: 0).then((_) => _pulseController.reverse());
      _lastBpm = currentBpm;
    }

    final t = AppTranslations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(t.get('live_session'), style: Theme.of(context).textTheme.headlineMedium),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined, color: AppTheme.secondarySlate),
          ),
          if (sensorProv.isRecording)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: TextButton.icon(
                onPressed: () => _confirmStopRecording(context, connProv, sensorProv),
                icon: const Icon(Icons.stop_circle, color: AppTheme.badgeRed, size: 20),
                label: Text(t.get('stop_recording').split(' ')[0], style: const TextStyle(color: AppTheme.badgeRed, fontWeight: FontWeight.bold)),
              ),
            ),
          IconButton(
            onPressed: () => _showExitConfirmation(context, connProv),
            icon: const Icon(Icons.close, color: AppTheme.secondarySlate),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          if (connProv.isDemoMode)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: AppTheme.accentAmber.withValues(alpha: 0.1),
              child: Row(
                children: [
                  const Icon(Icons.bolt, color: AppTheme.accentAmber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "⚡ ${t.get('demo_mode')}",
                    style: const TextStyle(color: AppTheme.accentAmber, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSessionHeader(context, connProv, sensorProv),
                  const SizedBox(height: 24),
                  _buildControlPanel(context, sensorProv),
                  const SizedBox(height: 24),
                  _buildStatGrid(context, sensorProv),
                  const SizedBox(height: 32),
                  _buildChairVisualization(context, connProv, sensorProv),
                  const SizedBox(height: 32),
                  _buildTrendCharts(context, sensorProv),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showExitConfirmation(BuildContext context, ConnectionProvider connProv) {
    showDialog(
      context: context,
      builder: (context) {
        final t = AppTranslations.of(context);
        return AlertDialog(
          title: Text(t.get('exit_dashboard')),
          content: Text(t.get('exit_warning')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(t.get('stay'))),
            TextButton(
              onPressed: () {
                connProv.disconnect();
                Navigator.pop(context);
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              child: Text(t.get('exit'), style: const TextStyle(color: AppTheme.badgeRed)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildControlPanel(BuildContext context, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    final connProv = Provider.of<ConnectionProvider>(context);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sensorProv.isRecording ? t.get('recording_session') : t.get('ready_to_start'),
                    style: TextStyle(
                      color: sensorProv.isRecording ? AppTheme.badgeRed : AppTheme.primaryTeal,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sensorProv.isRecording 
                        ? t.get('live_logging') 
                        : t.get('initialize_session'),
                    style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 13),
                  ),
                ],
              ),
              if (sensorProv.isRecording)
                _buildRecordingDot(),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                if (sensorProv.isRecording) {
                  _confirmStopRecording(context, connProv, sensorProv);
                } else {
                  sensorProv.startRecording();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: sensorProv.isRecording ? AppTheme.badgeRed : AppTheme.primaryTeal,
                foregroundColor: AppTheme.textPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(sensorProv.isRecording ? Icons.stop_rounded : Icons.play_arrow_rounded, size: 28),
                  const SizedBox(width: 12),
                  Text(
                    sensorProv.isRecording ? t.get('stop_recording') : t.get('start_session'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                  ),
                ],
              ),
            ),
          ),
          if (connProv.status == ConnectionStatus.disconnected || connProv.status == ConnectionStatus.error)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    connProv.connect(url: "ws://192.168.4.1:81"); 
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text("RECONNECT TO CHAIR"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryTeal,
                    side: const BorderSide(color: AppTheme.primaryTeal),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecordingDot() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.2, end: 1.0),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.badgeRed.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                CircleAvatar(backgroundColor: AppTheme.badgeRed, radius: 4),
                SizedBox(width: 6),
                Text("LIVE", style: TextStyle(color: AppTheme.badgeRed, fontSize: 10, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        );
      },
      onEnd: () {
        // This is a hack to make it loop, but TweenAnimationBuilder isn't the best for it.
        // For a simple pulsate it's okay.
      },
    );
  }

  void _confirmStopRecording(BuildContext context, ConnectionProvider connProv, SensorProvider sensorProv) {
    final record = sensorProv.stopRecording(isDemo: connProv.isDemoMode);
    final nameController = TextEditingController();
    final notesController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        final t = AppTranslations.of(context);
        return AlertDialog(
          title: Text(t.get('session_complete')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.get('enter_details')),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: t.get('subject_name'),
                    hintText: "e.g. John Doe",
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: t.get('clinical_notes'),
                    hintText: "Observations during session...",
                    prefixIcon: const Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 10),
                _buildSummaryRow(t.get('duration'), "${(record.durationSec / 60).floor()}:${(record.durationSec % 60).toString().padLeft(2, '0')}"),
                _buildSummaryRow(t.get('avg_bpm'), record.avgHeartRate.toStringAsFixed(0)),
                _buildSummaryRow(t.get('max_bpm'), record.maxHeartRate.toString()),
                _buildSummaryRow(t.get('stress_index'), record.stressIndex.toStringAsFixed(0)),
                _buildSummaryRow(t.get('abnormal_moves'), record.abnormalMoves.toString()),
                _buildSummaryRow("Vibration Activity", "${sensorProv.vibrationRate.toStringAsFixed(1)}%"),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                sensorProv.clearSession();
                Navigator.pop(context);
              },
              child: Text(t.get('discard'), style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final finalRecord = SessionRecord(
                  date: record.date,
                  durationSec: record.durationSec,
                  avgHeartRate: record.avgHeartRate,
                  movementRate: record.movementRate,
                  stressIndex: record.stressIndex,
                  maxHeartRate: record.maxHeartRate,
                  abnormalMoves: record.abnormalMoves,
                  isDemo: record.isDemo,
                  childName: nameController.text.isEmpty ? "Anonymous" : nameController.text,
                  notes: notesController.text,
                  rawReadings: record.rawReadings,
                );
                await sensorProv.saveSession(finalRecord);
                sensorProv.clearSession();
                if (context.mounted) {
                  sensorProv.setTabIndex(1); // Go to history
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryTeal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(t.get('save_session')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.secondarySlate)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildChairVisualization(BuildContext context, ConnectionProvider connProv, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    final reading = sensorProv.latestReading;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.get('postural_dist'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 20),
          Center(
            child: SizedBox(
              height: 400,
              child: AspectRatio(
                aspectRatio: 0.6,
                child: Stack(
                  children: [
                    // Chair Image
                    Center(
                      child: Opacity(
                        opacity: connProv.status == ConnectionStatus.connected ? 0.8 : 0.3,
                        child: ColorFiltered(
                          colorFilter: connProv.status == ConnectionStatus.connected 
                            ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                            : const ColorFilter.mode(Colors.grey, BlendMode.saturation),
                          child: Image.asset(
                            'assets/chair.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                    
                    if (connProv.status == ConnectionStatus.connected) ...[
                      // Back Sensors (Vertical)
                      _SensorPoint(label: t.get('back_top'), x: 0.50, y: 0.15, intensity: sensorProv.isSensorActive(reading?.backTop ?? 0) ? ((reading?.backTop ?? 0) / 100.0).clamp(0.3, 1.0) : 0.0),
                      _SensorPoint(label: t.get('back_bottom'), x: 0.50, y: 0.35, intensity: sensorProv.isSensorActive(reading?.backBottom ?? 0) ? ((reading?.backBottom ?? 0) / 100.0).clamp(0.3, 1.0) : 0.0),
                      
                      // Seat Sensors (Horizontal)
                      _SensorPoint(label: t.get('seat_l'), x: 0.35, y: 0.55, intensity: sensorProv.isSensorActive(reading?.seatL ?? 0) ? ((reading?.seatL ?? 0) / 100.0).clamp(0.3, 1.0) : 0.0),
                      _SensorPoint(label: t.get('seat_r'), x: 0.65, y: 0.55, intensity: sensorProv.isSensorActive(reading?.seatR ?? 0) ? ((reading?.seatR ?? 0) / 100.0).clamp(0.3, 1.0) : 0.0),
                    ] else 
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.signal_wifi_off, size: 48, color: Colors.grey),
                            const SizedBox(height: 8),
                            Text(
                              t.get('disconnected').toUpperCase(),
                              style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 2),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildSessionHeader(BuildContext context, ConnectionProvider connProv, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.get('session_duration'),
              style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.7), fontSize: 14),
            ),
            Text(
              sensorProv.formattedDuration,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(fontFamily: 'RobotoMono'),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getStatusColor(connProv.status).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              if (connProv.status == ConnectionStatus.connecting || connProv.status == ConnectionStatus.validating)
                const SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryTeal),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _getStatusColor(connProv.status),
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                _getStatusText(context, connProv),
                style: TextStyle(
                  color: _getStatusColor(connProv.status),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(ConnectionStatus status) {
    switch (status) {
      case ConnectionStatus.connected: return AppTheme.badgeGreen;
      case ConnectionStatus.connecting:
      case ConnectionStatus.validating: return AppTheme.primaryTeal;
      case ConnectionStatus.error: return AppTheme.badgeRed;
      case ConnectionStatus.disconnected: return Colors.grey;
    }
  }

  String _getStatusText(BuildContext context, ConnectionProvider connProv) {
    final t = AppTranslations.of(context);
    switch (connProv.status) {
      case ConnectionStatus.connected: return t.get('connected');
      case ConnectionStatus.connecting: return "Connecting...";
      case ConnectionStatus.validating: return "Checking Data...";
      case ConnectionStatus.error: return "Error";
      case ConnectionStatus.disconnected: return t.get('disconnected');
    }
  }

  Widget _buildStatGrid(BuildContext context, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.4,
      children: [
        _buildStatCard(
          t.get('movement'),
          "${sensorProv.movementRate.toStringAsFixed(1)}%",
          Icons.vibration,
          AppTheme.primaryTeal,
        ),
        _buildHeartRateCard(context, sensorProv),
        _buildStatCard(
          t.get('stress_index'),
          sensorProv.stressIndex.toStringAsFixed(0),
          Icons.psychology,
          AppTheme.badgeOrange,
        ),
        _buildStatCard(
          "Vib. Level",
          sensorProv.latestReading != null ? _getMaxHits(sensorProv.latestReading!).toString() : "0",
          Icons.sensors_rounded,
          sensorProv.isSensorAbnormal(_getMaxHits(sensorProv.latestReading ?? SensorReading(movement: 0, vibration: 0, heartRate: 0, timestamp: 0))) ? AppTheme.badgeOrange : AppTheme.badgeGreen,
        ),
      ],
    );
  }

  int _getMaxHits(SensorReading r) {
    final values = [r.seatL, r.seatR, r.backTop, r.backBottom];
    return values.reduce((a, b) => a > b ? a : b);
  }

  Widget _buildHeartRateCard(BuildContext context, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ScaleTransition(
            scale: _pulseAnimation,
            child: const Icon(Icons.favorite, color: AppTheme.badgeRed, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${sensorProv.latestReading?.heartRate ?? 0} BPM",
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textPrimary),
              ),
              Text(
                t.get('live_heart_rate'),
                style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textPrimary),
              ),
              Text(
                title,
                style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrendCharts(BuildContext context, SensorProvider sensorProv) {
    final t = AppTranslations.of(context);
    return Column(
      children: [
        _buildChart(
          context,
          title: t.get('vital_trends'),
          color: AppTheme.badgeRed,
          spots: sensorProv.sessionData.asMap().entries.map((e) {
            return FlSpot(e.key.toDouble(), e.value.heartRate.toDouble());
          }).toList(),
          minY: 60,
          maxY: 130,
        ),
        const SizedBox(height: 24),
        _buildChart(
          context,
          title: t.get('movement_analysis'),
          color: AppTheme.primaryTeal,
          spots: sensorProv.sessionData.asMap().entries.map((e) {
            return FlSpot(e.key.toDouble(), e.value.movement.toDouble());
          }).toList(),
          minY: 0,
          maxY: 1.2,
          isStepChart: true,
        ),
      ],
    );
  }

  Widget _buildChart(
    BuildContext context, {
    required String title,
    required Color color,
    required List<FlSpot> spots,
    required double minY,
    required double maxY,
    bool isStepChart = false,
  }) {
    return Container(
      height: 220,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.secondarySlate),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: Colors.grey.withValues(alpha: 0.1),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 10, // Show every 10 seconds/points
                      getTitlesWidget: (value, meta) {
                        if (value % 40 != 0) return const SizedBox(); // Every 20 seconds
                        final totalSeconds = (value * 0.5).toInt();
                        final minutes = totalSeconds ~/ 60;
                        final seconds = totalSeconds % 60;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}",
                            style: TextStyle(color: Colors.grey.withValues(alpha: 0.5), fontSize: 10),
                          ),
                        );
                      },

                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),

                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: !isStepChart,
                    isStepLineChart: isStepChart,
                    color: color,
                    barWidth: 3,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: color.withValues(alpha: 0.1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SensorPoint extends StatelessWidget {
  final String label;
  final double x;
  final double y;
  final double intensity;

  const _SensorPoint({
    required this.label,
    required this.x,
    required this.y,
    required this.intensity,
  });

  @override
  Widget build(BuildContext context) {
    bool active = intensity > 0.05;
    // Heatmap colors: Blue (Low) -> Teal (Mid) -> Orange (High)
    Color pointColor = AppTheme.primaryTeal;
    if (intensity > 0.7) pointColor = AppTheme.badgeRed;
    else if (intensity > 0.4) pointColor = AppTheme.badgeOrange;
    
    return Align(
      alignment: FractionalOffset(x, y),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 14 + (intensity * 10),
            height: 14 + (intensity * 10),
            decoration: BoxDecoration(
              color: active ? pointColor.withValues(alpha: 0.3 + (intensity * 0.7)) : Colors.grey.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              boxShadow: active ? [
                BoxShadow(
                  color: pointColor.withValues(alpha: intensity * 0.5),
                  blurRadius: 10 * intensity,
                  spreadRadius: 2 * intensity,
                )
              ] : [],
            ),
            child: Center(
              child: Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? pointColor : Colors.grey.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: active ? pointColor : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}