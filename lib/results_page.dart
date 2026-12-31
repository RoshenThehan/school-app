import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';
import 'theme/school_theme.dart';
import 'widgets/school_widgets.dart';

/// Student portal · term test results lookup.
class ResultsPage extends StatefulWidget {
  const ResultsPage({super.key});

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  final admissionController = TextEditingController();
  final pinController = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    admissionController.dispose();
    pinController.dispose();
    super.dispose();
  }

  Future<void> checkResults() async {
    final admission = admissionController.text.trim();
    final pin = pinController.text.trim();

    if (admission.isEmpty || pin.isEmpty) {
      showMessage(context, 'Please enter your admission number and PIN.', error: true);
      return;
    }

    setState(() => loading = true);

    try {
      final execution = await AppwriteService.checkResults(
        admissionNumber: admission,
        pin: pin,
      );

      if (!mounted) return;

      if (execution['status'] != 'completed') {
        _showError('The results service could not complete your request.');
        return;
      }

      final decoded = jsonDecode(execution['response'] as String);
      if (decoded is! Map<String, dynamic>) {
        _showError('The server returned an unexpected response.');
        return;
      }

      if (decoded['results'] is! List) {
        final message = decoded['message']?.toString();
        _showError(
          message == null || message.isEmpty
              ? 'No results were returned. Please check your details.'
              : message,
        );
        return;
      }

      final results = List<dynamic>.from(decoded['results'] as List);
      if (results.isEmpty) {
        _showError('No published results are available yet.');
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsDisplayPage(
            studentName: decoded['studentName']?.toString() ?? '',
            admissionNumber:
                decoded['admissionNumber']?.toString() ?? admission,
            results: results,
            attendance: decoded['attendance'] is List ? List<dynamic>.from(decoded['attendance'] as List) : const [],
          ),
        ),
      );
    } on FormatException {
      if (!mounted) return;
      _showError('The results response could not be read. Please try again.');
    } catch (_) {
      if (!mounted) return;
      _showError('Unable to connect. Please try again later.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _showError(String message) {
    showMessage(context, message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Term Test Results')),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 16, SchoolSpace.page, 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: SchoolColors.heroGradient,
                      borderRadius: BorderRadius.circular(SchoolSpace.radiusLg),
                      border: Border.all(color: SchoolColors.gold.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: SchoolColors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: SchoolColors.gold.withValues(alpha: 0.4)),
                          ),
                          child: const Icon(Icons.assessment_rounded, size: 30, color: SchoolColors.goldLight),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('STUDENT PORTAL',
                                  style: TextStyle(color: SchoolColors.goldLight, fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.4)),
                              const SizedBox(height: 4),
                              Text('Check your results',
                                  style: SchoolText.title.copyWith(color: SchoolColors.white, fontSize: 19)),
                              const SizedBox(height: 4),
                              Text(
                                'Enter your admission number and verification PIN.',
                                style: SchoolText.bodySmall.copyWith(color: SchoolColors.white.withValues(alpha: 0.78)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SchoolCard(
                    shadow: !isDark,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: admissionController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Admission Number',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: pinController,
                          obscureText: true,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          decoration: const InputDecoration(
                            labelText: 'Verification PIN',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                        ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: loading ? null : checkResults,
                          icon: loading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: SchoolColors.white),
                                )
                              : const Icon(Icons.search_rounded, size: 20),
                          label: Text(loading ? 'Checking…' : 'Check Results'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Only published results are shown. Keep your PIN private.',
                      textAlign: TextAlign.center,
                      style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Student portal · published results grouped by term.
class ResultsDisplayPage extends StatelessWidget {
  final String studentName;
  final String admissionNumber;
  final List<dynamic> results;
  final List<dynamic> attendance;

  const ResultsDisplayPage({
    super.key,
    required this.studentName,
    required this.admissionNumber,
    required this.results,
    this.attendance = const [],
  });

  double _scoreOf(dynamic item) {
    final score = item['score'];
    return score is num ? score.toDouble() : 0.0;
  }

  String _gradeFor(double score) {
    if (score >= 75) return 'A';
    if (score >= 65) return 'B';
    if (score >= 55) return 'C';
    if (score >= 45) return 'S';
    return 'F';
  }

  Color _colorFor(double score) {
    if (score >= 75) return SchoolColors.success;
    if (score >= 55) return SchoolColors.info;
    if (score >= 45) return SchoolColors.warning;
    return SchoolColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groupedResults = <String, List<dynamic>>{};

    for (final item in results) {
      final term = item['term']?.toString() ?? 'Other';
      groupedResults.putIfAbsent(term, () => []).add(item);
    }

    const termOrder = ['1st Term', '2nd Term', '3rd Term'];
    final terms = groupedResults.keys.toList()
      ..sort((a, b) {
        final aIndex = termOrder.indexOf(a);
        final bIndex = termOrder.indexOf(b);
        if (aIndex == -1 && bIndex == -1) return a.compareTo(b);
        if (aIndex == -1) return 1;
        if (bIndex == -1) return -1;
        return aIndex.compareTo(bIndex);
      });

    final allScores = results.map(_scoreOf).toList();
    final overallAverage = allScores.isEmpty
        ? 0.0
        : allScores.reduce((a, b) => a + b) / allScores.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Student Results')),
      body: ResponsiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(SchoolSpace.page, 14, SchoolSpace.page, 28),
          children: [
            SchoolCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  InitialsAvatar(studentName.isEmpty ? 'Student' : studentName, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          studentName.isEmpty ? 'Student' : studentName,
                          style: SchoolText.headline.copyWith(fontSize: 19),
                        ),
                        const SizedBox(height: 3),
                        Text('Admission No. $admissionNumber', style: SchoolText.bodySmall),
                        const SizedBox(height: 2),
                        Text('Academic Year 2026', style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Overall average',
                    value: '${overallAverage.toStringAsFixed(1)}%',
                    icon: Icons.insights_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Subjects',
                    value: '${results.length}',
                    icon: Icons.menu_book_rounded,
                    tint: SchoolColors.navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final term in terms)
              SchoolCard(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 22,
                          decoration: BoxDecoration(
                            gradient: SchoolColors.goldGradient,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(term, style: SchoolText.title.copyWith(fontSize: 16)),
                        ),
                        SchoolTag(
                          groupedResults[term]!.isEmpty
                              ? 'No marks'
                              : 'Avg ${(groupedResults[term]!.fold<double>(0, (sum, item) => sum + _scoreOf(item)) / groupedResults[term]!.length).toStringAsFixed(1)}%',
                          color: SchoolColors.navy,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final item in groupedResults[term]!)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item['subject']?.toString() ?? 'Subject', style: SchoolText.subtitle),
                                  if ((item['examName']?.toString() ?? '').isNotEmpty)
                                    Text(item['examName'].toString(), style: SchoolText.caption.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              width: 52,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _colorFor(_scoreOf(item)).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: _colorFor(_scoreOf(item)).withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                _scoreOf(item).toStringAsFixed(0),
                                style: SchoolText.subtitle.copyWith(color: _colorFor(_scoreOf(item))),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _gradeFor(_scoreOf(item)),
                              style: SchoolText.title.copyWith(color: _colorFor(_scoreOf(item))),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SectionHeader('Attendance history'),
            if (attendance.isEmpty)
              const EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'No attendance records yet',
                message: 'Your attendance history will appear here when the school records it.',
              )
            else
              ...attendance.map((record) {
                final status = record is Map ? record['status']?.toString() ?? 'Unknown' : 'Unknown';
                final color = status == 'Present'
                    ? SchoolColors.success
                    : status == 'Absent'
                        ? SchoolColors.danger
                        : SchoolColors.warning;
                return SchoolCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.event_available_outlined, color: color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(record is Map ? record['date']?.toString() ?? 'Date unavailable' : 'Date unavailable', style: SchoolText.subtitle),
                            if (record is Map && (record['remarks']?.toString() ?? '').isNotEmpty)
                              Text(record['remarks'].toString(), style: SchoolText.caption),
                          ],
                        ),
                      ),
                      SchoolTag(status, color: color),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
