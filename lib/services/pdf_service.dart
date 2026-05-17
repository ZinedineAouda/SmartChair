import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/session_record.dart';
import '../l10n/app_translations.dart';
import 'package:intl/intl.dart';

class PdfService {
  static Future<void> exportSessionPdf(SessionRecord session, AppTranslations t) async {
    final pdf = pw.Document();
    
    final isArabic = t.locale.languageCode == 'ar';
    
    // We need a font that supports Arabic for the Arabic report
    final baseFont = isArabic 
        ? await PdfGoogleFonts.cairoRegular() 
        : await PdfGoogleFonts.interRegular();
    final boldFont = isArabic 
        ? await PdfGoogleFonts.cairoBold() 
        : await PdfGoogleFonts.interBold();
    
    // For Arabic support, we might need a specific font if the user switches to Arabic
    // For simplicity, we'll try to use a font that might have broader support if possible
    // but typically you need to load a specific TTF for Arabic.
    
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    final durationStr = "${(session.durationSec / 60).floor()}${t.get('minutes')} ${session.durationSec % 60}${t.get('seconds')}";

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        theme: pw.ThemeData.withFont(
          base: baseFont,
          bold: boldFont,
        ),
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(t.get('app_title'), style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)),
                    pw.Text(t.get('clinical_report'), style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(dateFormat.format(session.date), style: const pw.TextStyle(fontSize: 10)),
                    pw.Text("${t.get('session_id')}: #${session.id ?? 'DEMO'}", style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
            pw.Divider(thickness: 2, color: PdfColors.teal, height: 20),
            
            // Patient Info
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  _infoItem(t.get('patient'), session.childName),
                  _infoItem(t.get('duration'), durationStr),
                  _infoItem(t.get('stress_index'), session.stressIndex.toStringAsFixed(1)),
                ],
              ),
            ),
            pw.SizedBox(height: 20),

            // Summary Stats
            pw.Text(t.get('vital_trends'), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _tableHeader(t.get('heart_rate')),
                    _tableHeader(t.get('movement')),

                  ],
                ),
                pw.TableRow(
                  children: [
                    _tableCell("${session.avgHeartRate.toStringAsFixed(0)} BPM (Avg) / ${session.maxHeartRate} (Max)"),
                    _tableCell("${session.movementRate.toStringAsFixed(1)}% / ${session.abnormalMoves} ${t.get('abnormal')}"),

                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),

            // Postural Heatmap
            pw.Text(t.get('postural_dist'), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            _buildPosturalMap(session),
            pw.SizedBox(height: 20),

            // Clinical Notes
            pw.Text(t.get('clinical_notes_title'), style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
              ),
              child: pw.Text(session.notes.isNotEmpty ? session.notes : "No clinical notes provided for this session."),
            ),
            
            pw.Spacer(),
            pw.Divider(),
            pw.Align(
              alignment: pw.Alignment.center,
              child: pw.Text("Generated by SmartChair Clinical Monitoring System", style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500)),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  static pw.Widget _infoItem(String label, String value) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
        pw.Text(value, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
    );
  }

  static pw.Widget _tableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 10)),
    );
  }

  static pw.Widget _buildPosturalMap(SessionRecord session) {
    if (session.rawReadings.isEmpty) return pw.Text("No postural data available.");

    // Simple heatmap representation using a grid
    // In a real app we'd aggregate the rawReadings to find the dominant pattern
    // For now, we'll show a sample grid representing the 8 sensors
    
    return pw.Center(
      child: pw.Container(
        width: 200,
        height: 200,
        child: pw.Column(
          children: [
            // Back
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                _heatBox(0.8), // Back L
                pw.SizedBox(width: 5),
                _heatBox(0.3), // Back R
              ],
            ),
            pw.SizedBox(height: 5),
            // Seat
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                _heatBox(0.9), // Seat BL
                pw.SizedBox(width: 5),
                _heatBox(0.7), // Seat BR
              ],
            ),
            pw.SizedBox(height: 5),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                _heatBox(0.4), // Seat FL
                pw.SizedBox(width: 5),
                _heatBox(0.2), // Seat FR
              ],
            ),
            pw.SizedBox(height: 5),
            // Legs
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                _heatBox(0.1), // Leg L
                pw.SizedBox(width: 40),
                _heatBox(0.1), // Leg R
              ],
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _heatBox(double intensity) {
    final color = PdfColor.fromInt(
      (0xFF008080 & 0x00FFFFFF) | ((intensity * 255).toInt() << 24)
    );
    final heatColor = intensity > 0.5 ? PdfColors.teal : PdfColors.teal100;
    
    return pw.Container(
      width: 40,
      height: 40,
      decoration: pw.BoxDecoration(
        color: heatColor,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
      ),
    );
  }
}
