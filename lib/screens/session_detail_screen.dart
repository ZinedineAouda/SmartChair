import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/session_record.dart';
import '../models/sensor_reading.dart';
import '../theme/app_theme.dart';
import '../l10n/app_translations.dart';
import '../services/pdf_service.dart';

class SessionDetailScreen extends StatelessWidget {
  final SessionRecord session;
  const SessionDetailScreen({super.key, required this.session});

  double _getAvg(List<SensorReading> readings, num Function(SensorReading) picker) {
    if (readings.isEmpty) return 0;
    double sum = readings.map((r) => picker(r).toDouble()).reduce((a, b) => a + b);
    return sum / readings.length;
  }

  double _getMax(List<SensorReading> readings, num Function(SensorReading) picker) {
    if (readings.isEmpty) return 0;
    return readings.map((r) => picker(r).toDouble()).reduce((a, b) => a > b ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppTranslations.of(context);
    final readings = session.rawReadings;
    
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Text(t.get('clinical_report')),
        backgroundColor: Colors.transparent,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: t.get('export_pdf'),
            onPressed: () => PdfService.exportSessionPdf(session, t),
          ),
          IconButton(
            icon: const Icon(Icons.copy_outlined),
            onPressed: () {
              final summary = _generateClinicalSummary(t);
              Clipboard.setData(ClipboardData(text: summary));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(t.get('copied_to_clipboard'))),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPatientHeader(context, t),
            const SizedBox(height: 24),
            _buildKeyMetricsGrid(t),
            const SizedBox(height: 32),
            _buildSectionTitle(t.get('postural_dist'), "Intensity heatmap of the session average"),
            const SizedBox(height: 16),
            _buildHeatMapSection(readings, t),
            const SizedBox(height: 32),
            _buildSectionTitle(t.get('vital_trends'), "Chronological data progression"),
            const SizedBox(height: 16),
            _buildTrendSection(readings, t),
            const SizedBox(height: 32),
            _buildSectionTitle(t.get('movement_analysis'), "Frequency of physical shifting during therapy"),
            const SizedBox(height: 16),
            _buildMovementAnalysis(readings, t),
            if (session.notes.isNotEmpty) ...[
              const SizedBox(height: 32),
              _buildNotesSection(t),
            ],
            const SizedBox(height: 32),
            _buildRawDataAction(context, t),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildRawDataAction(BuildContext context, AppTranslations t) {
    return Center(
      child: TextButton.icon(
        onPressed: () {
          _showRawData(context, t);
        },
        icon: const Icon(Icons.code, size: 16),
        label: Text(t.get('view_raw_data')),
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.secondarySlate.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  void _showRawData(BuildContext context, AppTranslations t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardWhite,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(t.get('raw_log'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
            Text(t.get('datapoints'), style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text("${session.rawReadings.length} ${t.get('snapshots')}", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    JsonEncoder.withIndent('  ').convert(session.rawReadings.map((e) => e.toJson()).toList()),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.secondarySlate),
        ),
        Text(
          subtitle,
          style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.5), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildPatientHeader(BuildContext context, AppTranslations t) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryTeal.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.badge_outlined, color: AppTheme.primaryTeal, size: 28),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.childName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppTheme.secondarySlate),
                ),
                Text(
                  "${DateFormat('EEEE, MMMM dd').format(session.date)} • ${DateFormat('HH:mm').format(session.date)}",
                  style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.5), fontSize: 13),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(t.get('session_id'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
              Text("#${session.id ?? '---'}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKeyMetricsGrid(AppTranslations t) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildMetricCard(
          t.get('stress_index'), 
          "${session.stressIndex.toStringAsFixed(0)}", 
          Icons.psychology, 
          session.stressIndex > 70 ? AppTheme.badgeRed : (session.stressIndex > 40 ? AppTheme.badgeOrange : AppTheme.primaryTeal),
          showProgress: true,
          progressValue: session.stressIndex / 100,
        ),
        _buildMetricCard(
          t.get('duration'), 
          "${(session.durationSec / 60).floor()}${t.get('minutes')} ${session.durationSec % 60}${t.get('seconds')}", 
          Icons.timer, 
          AppTheme.primaryTeal,
        ),
        _buildMetricCard(
          t.get('avg_bpm'), 
          "${session.avgHeartRate.toStringAsFixed(0)} BPM", 
          Icons.favorite, 
          AppTheme.badgeRed,
        ),
        _buildMetricCard(
          t.get('max_bpm'), 
          "${session.maxHeartRate} BPM", 
          Icons.favorite_outline, 
          AppTheme.badgeRed,
        ),

        _buildMetricCard(
          t.get('avg_movement'), 
          "${session.movementRate.toStringAsFixed(1)}%", 
          Icons.vibration, 
          AppTheme.primaryTeal,
          showProgress: true,
          progressValue: session.movementRate / 100,
        ),
        _buildMetricCard(
          t.get('abnormal_moves_count'), 
          "${session.abnormalMoves}", 
          Icons.warning_amber_rounded, 
          AppTheme.badgeOrange,
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String label, 
    String value, 
    IconData icon, 
    Color color, {
    bool showProgress = false,
    double progressValue = 0,
    String? unit,
  }) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 24),
              if (unit != null)
                Text(
                  unit,
                  style: TextStyle(color: color.withValues(alpha: 0.5), fontSize: 10, fontWeight: FontWeight.bold),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.textPrimary),
              ),
              if (showProgress) ...[
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progressValue,
                    backgroundColor: color.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 4,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(color: AppTheme.secondarySlate.withValues(alpha: 0.6), fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeatMapSection(List<SensorReading> readings, AppTranslations t) {
    return Container(
      height: 400,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        child: Stack(
          children: [
            // Background grid pattern
            Positioned.fill(
              child: Opacity(
                opacity: 0.05,
                child: CustomPaint(painter: GridPainter()),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: AspectRatio(
                  aspectRatio: 0.6,
                  child: Stack(
                    children: [
                      // Chair Image Background
                      Center(
                        child: Opacity(
                          opacity: 0.15,
                          child: Image.asset(
                            'assets/chair.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      _SensorPoint(label: t.get('back_top'), x: 0.50, y: 0.15, intensity: _getAvg(readings, (r) => r.backTop) / 4095.0),
                      _SensorPoint(label: t.get('back_bottom'), x: 0.50, y: 0.35, intensity: _getAvg(readings, (r) => r.backBottom) / 4095.0),
                      _SensorPoint(label: t.get('seat_l'), x: 0.35, y: 0.55, intensity: _getAvg(readings, (r) => r.seatL) / 4095.0),
                      _SensorPoint(label: t.get('seat_r'), x: 0.65, y: 0.55, intensity: _getAvg(readings, (r) => r.seatR) / 4095.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              right: 16,
              child: _buildHeatLegend(t),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeatLegend(AppTranslations t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.get('low'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(width: 4),
          Container(
            width: 60,
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: const LinearGradient(colors: [AppTheme.primaryTeal, AppTheme.badgeOrange, AppTheme.badgeRed]),
            ),
          ),
          const SizedBox(width: 4),
          Text(t.get('high'), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildTrendSection(List<SensorReading> readings, AppTranslations t) {
    return Column(
      children: [
        _buildChartCard(
          title: "${t.get('heart_rate')} (BPM)",
          subtitle: "${t.get('max_bpm')}: ${_getMax(readings, (r) => r.heartRate).toStringAsFixed(0)} BPM",
          color: AppTheme.badgeRed,
          spots: readings.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.heartRate.toDouble())).toList(),
          minY: 40,
          maxY: 160,
          icon: Icons.favorite,
        ),

      ],
    );
  }

  Widget _buildMovementAnalysis(List<SensorReading> readings, AppTranslations t) {
    final leftPressure = _getAvg(readings, (r) => r.seatL);
    final rightPressure = _getAvg(readings, (r) => r.seatR);
    final totalPressure = leftPressure + rightPressure;
    final leftPercent = totalPressure > 0 ? (leftPressure / totalPressure) : 0.5;
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.get('postural_balance'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 20),
          Row(
            children: [
              _buildDistributionItem(t.get('left_bias'), leftPercent, Colors.indigo),
              _buildDistributionItem(t.get('right_bias'), 1.0 - leftPercent, Colors.indigoAccent),
            ],
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Text(t.get('interpretation'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          _buildInterpretationText(t),
        ],
      ),
    );
  }

  Widget _buildInterpretationText(AppTranslations t) {
    String text = "";
    if (session.stressIndex > 70) {
      text = "${t.get('critical')}: High stress markers detected. Persistent restlessness and frequent movement suggest significant arousal.";
    } else if (session.stressIndex > 40) {
      text = "${t.get('moderate')}: Child showed signs of restlessness. Biofeedback indicates intermittent focus.";
    } else {
      text = "${t.get('stable')}: Physiological markers remained within baseline ranges. Child appeared comfortable and engaged.";
    }
    
    if (session.movementRate > 30 || session.abnormalMoves > 5) {
      text += " Note: High motor activity or abnormal movements detected may indicate sensory seeking behavior.";
    }
    
    return Text(
      text,
      style: const TextStyle(fontSize: 13, color: AppTheme.secondarySlate, height: 1.5),
    );
  }

  Widget _buildDistributionItem(String label, double percent, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label (${(percent * 100).toStringAsFixed(0)}%)", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            height: 8,
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard({
    required String title,
    required String subtitle,
    required Color color,
    required List<FlSpot> spots,
    required double minY,
    required double maxY,
    required IconData icon,
  }) {
    return Container(
      height: 240,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: LineChart(
              LineChartData(
                minY: minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withValues(alpha: 0.1), strokeWidth: 1),
                ),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: color,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true, 
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.0)],
                      ),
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

  Widget _buildNotesSection(AppTranslations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardWhite,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.ambientShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description_outlined, color: AppTheme.primaryTeal, size: 20),
              const SizedBox(width: 12),
              Text(t.get('clinical_notes_title'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            session.notes,
            style: const TextStyle(height: 1.6, color: AppTheme.secondarySlate, fontSize: 14),
          ),
        ],
      ),
    );
  }

  String _generateClinicalSummary(AppTranslations t) {
    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(session.date);
    return """
SMARTCHAIR CLINICAL REPORT
-------------------------
Patient: ${session.childName}
Date: $dateStr
Duration: ${(session.durationSec / 60).floor()}m ${session.durationSec % 60}s
Demo Mode: ${session.isDemo ? 'Yes' : 'No'}

KEY METRICS
- Stress Index: ${session.stressIndex.toStringAsFixed(1)}/100
- Avg Heart Rate: ${session.avgHeartRate.toStringAsFixed(0)} BPM
- Max Heart Rate: ${session.maxHeartRate} BPM
- Movement Rate: ${session.movementRate.toStringAsFixed(1)}%
- Abnormal Moves: ${session.abnormalMoves}

CLINICAL NOTES
${session.notes.isEmpty ? 'No notes recorded.' : session.notes}

Generated by SmartChair Pro
""";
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
              color: AppTheme.cardWhite.withValues(alpha: 0.8),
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

class GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.secondarySlate
      ..strokeWidth = 1;

    for (double i = 0; i <= size.width; i += 20) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = 0; i <= size.height; i += 20) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}