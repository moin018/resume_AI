import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../domain/resume_content.dart';
import '../domain/resume_pdf_generator.dart';
import '../domain/resume_template.dart';

/// Visual settings that differ between templates.
class _Style {
  const _Style({
    required this.accent,
    required this.nameSize,
    required this.headingSize,
    required this.bodySize,
    required this.gap,
    required this.centered,
    required this.band,
  });

  final PdfColor accent;
  final double nameSize;
  final double headingSize;
  final double bodySize;
  final double gap;
  final bool centered;
  final bool band; // coloured header band

  static _Style of(ResumeTemplate t) {
    switch (t.id) {
      case 'modern':
        return const _Style(
          accent: PdfColor.fromInt(0xFF2563EB),
          nameSize: 26,
          headingSize: 12.5,
          bodySize: 10.5,
          gap: 10,
          centered: false,
          band: true,
        );
      case 'compact':
        return const _Style(
          accent: PdfColor.fromInt(0xFF0B2A5B),
          nameSize: 20,
          headingSize: 10.5,
          bodySize: 9,
          gap: 6,
          centered: false,
          band: false,
        );
      default:
        return const _Style(
          accent: PdfColors.black,
          nameSize: 24,
          headingSize: 12,
          bodySize: 10.5,
          gap: 9,
          centered: true,
          band: false,
        );
    }
  }
}

class PdfPackageResumeGenerator implements ResumePdfGenerator {
  static const _navy = PdfColor.fromInt(0xFF0B2A5B);

  /// Tries to load a Unicode-friendly font (needs internet once); falls back to the
  /// built-in Helvetica, which only supports basic Latin characters.
  Future<pw.ThemeData> _theme() async {
    try {
      final base = await PdfGoogleFonts.notoSansRegular().timeout(const Duration(seconds: 6));
      final bold = await PdfGoogleFonts.notoSansBold().timeout(const Duration(seconds: 6));
      final italic = await PdfGoogleFonts.notoSansItalic().timeout(const Duration(seconds: 6));
      return pw.ThemeData.withFont(base: base, bold: bold, italic: italic);
    } catch (_) {
      return pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        italic: pw.Font.helveticaOblique(),
      );
    }
  }

  @override
  Future<Uint8List> generate(ResumeContent c, ResumeTemplate template) async {
    final s = _Style.of(template);
    final doc = pw.Document(title: c.fullName.isEmpty ? 'Resume' : '${c.fullName} - Resume');

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.symmetric(horizontal: s.gap * 4, vertical: s.gap * 3.5),
          theme: await _theme(),
        ),
        build: (context) => [
          _header(c, s),
          pw.SizedBox(height: s.gap * 1.2),
          if (c.summary.trim().isNotEmpty)
            ..._section('Summary', s, [pw.Text(c.summary.trim(), style: _body(s))]),
          if (c.experience.any((e) => !e.isEmpty))
            ..._section('Experience', s, [
              for (final e in c.experience.where((e) => !e.isEmpty)) _experience(e, s),
            ]),
          if (c.education.any((e) => !e.isEmpty))
            ..._section('Education', s, [
              for (final e in c.education.where((e) => !e.isEmpty)) _education(e, s),
            ]),
          if (c.skills.isNotEmpty)
            ..._section('Skills', s, [pw.Text(c.skills.join('  •  '), style: _body(s))]),
          if (c.projects.any((p) => !p.isEmpty))
            ..._section('Projects', s, [
              for (final p in c.projects.where((p) => !p.isEmpty)) _project(p, s),
            ]),
          if (c.certifications.isNotEmpty)
            ..._section('Certifications', s, [
              for (final cert in c.certifications) _bullet(cert, s),
            ]),
        ],
      ),
    );
    return doc.save();
  }

  pw.TextStyle _body(_Style s, {bool bold = false, bool italic = false, PdfColor? color}) =>
      pw.TextStyle(
        fontSize: s.bodySize,
        lineSpacing: 2,
        color: color ?? PdfColors.grey900,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
      );

  pw.Widget _header(ResumeContent c, _Style s) {
    final contact = [c.email, c.phone, c.location].where((v) => v.trim().isNotEmpty).join('   |   ');
    final links = c.links.join('   |   ');
    final align = s.centered ? pw.CrossAxisAlignment.center : pw.CrossAxisAlignment.start;
    final textAlign = s.centered ? pw.TextAlign.center : pw.TextAlign.left;
    final onBand = s.band;
    final nameColor = onBand ? PdfColors.white : (s.centered ? PdfColors.black : _navy);
    final subColor = onBand ? PdfColors.white : PdfColors.grey800;

    final content = pw.Column(
      crossAxisAlignment: align,
      children: [
        pw.Text(
          c.fullName.trim().isEmpty ? 'Your Name' : c.fullName.trim(),
          textAlign: textAlign,
          style: pw.TextStyle(fontSize: s.nameSize, fontWeight: pw.FontWeight.bold, color: nameColor),
        ),
        if (c.headline.trim().isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 3),
            child: pw.Text(c.headline.trim(),
                textAlign: textAlign,
                style: pw.TextStyle(fontSize: s.bodySize + 2, color: subColor)),
          ),
        if (contact.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(contact,
                textAlign: textAlign, style: pw.TextStyle(fontSize: s.bodySize, color: subColor)),
          ),
        if (links.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 2),
            child: pw.Text(links,
                textAlign: textAlign, style: pw.TextStyle(fontSize: s.bodySize - 0.5, color: subColor)),
          ),
      ],
    );

    if (!onBand) return pw.SizedBox(width: double.infinity, child: content);
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: const pw.BoxDecoration(
        color: _navy,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: content,
    );
  }

  List<pw.Widget> _section(String title, _Style s, List<pw.Widget> children) {
    return [
      pw.SizedBox(height: s.gap),
      pw.Text(
        title.toUpperCase(),
        style: pw.TextStyle(
          fontSize: s.headingSize,
          fontWeight: pw.FontWeight.bold,
          color: s.accent,
          letterSpacing: 1,
        ),
      ),
      pw.Divider(thickness: 0.8, color: s.accent, height: 6),
      pw.SizedBox(height: s.gap / 2),
      ...children,
    ];
  }

  pw.Widget _bullet(String text, _Style s) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2, left: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(width: 10, child: pw.Text('•', style: _body(s))),
          pw.Expanded(child: pw.Text(text, style: _body(s))),
        ],
      ),
    );
  }

  pw.Widget _twoColumn(String left, String right, _Style s, {bool boldLeft = true}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: pw.Text(left, style: _body(s, bold: boldLeft))),
        if (right.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 8),
            child: pw.Text(right, style: _body(s, color: PdfColors.grey700)),
          ),
      ],
    );
  }

  pw.Widget _experience(ExperienceItem e, _Style s) {
    final dates = [e.start, if (e.current) 'Present' else e.end]
        .where((v) => v.trim().isNotEmpty)
        .join(' - ');
    final sub = [e.company, e.location].where((v) => v.trim().isNotEmpty).join(', ');
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: s.gap),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _twoColumn(e.title.isEmpty ? e.company : e.title, dates, s),
          if (sub.isNotEmpty && e.title.isNotEmpty)
            pw.Text(sub, style: _body(s, italic: true, color: PdfColors.grey700)),
          pw.SizedBox(height: 2),
          for (final b in e.bullets) _bullet(b, s),
        ],
      ),
    );
  }

  pw.Widget _education(EducationItem e, _Style s) {
    final dates = [e.start, e.end].where((v) => v.trim().isNotEmpty).join(' - ');
    final degree = [e.degree, e.field].where((v) => v.trim().isNotEmpty).join(' in ');
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: s.gap / 2),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _twoColumn(degree.isEmpty ? e.school : degree, dates, s),
          if (degree.isNotEmpty && e.school.isNotEmpty)
            pw.Text(e.school, style: _body(s, italic: true, color: PdfColors.grey700)),
        ],
      ),
    );
  }

  pw.Widget _project(ProjectItem p, _Style s) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: s.gap / 1.5),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _twoColumn(p.name, p.link, s),
          if (p.description.isNotEmpty) pw.Text(p.description, style: _body(s)),
        ],
      ),
    );
  }
}
