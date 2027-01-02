import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'services/appwrite_service.dart';

class ResultsPage extends StatefulWidget {
  const ResultsPage({super.key});

  @override
  State<ResultsPage> createState() => _ResultsPageState();
}

class _ResultsPageState extends State<ResultsPage> {
  final admissionController = TextEditingController();
  final pinController = TextEditingController();
  bool loading = false;
  bool hidePin = true;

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your admission number and PIN.'),
        ),
      );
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Term Test Results'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF292331), Color(0xFF17263A)]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.school_rounded, size: 42, color: Color(0xFFEC82B2)),
                SizedBox(height: 18),
                Text('Your progress, at a glance.', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text('View your published term test results securely.', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Check Your Results',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'Enter your admission number and verification PIN.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          TextField(
            controller: admissionController,
            decoration: const InputDecoration(
              labelText: 'Admission Number',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.badge),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: pinController,
            obscureText: hidePin,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Verification PIN',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                tooltip: hidePin ? 'Show PIN' : 'Hide PIN',
                onPressed: () => setState(() => hidePin = !hidePin),
                icon: Icon(hidePin ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              ),
            ),
          ),
          const SizedBox(height: 25),
          FilledButton(
            onPressed: loading ? null : checkResults,
            child: Text(loading ? 'Checking...' : 'Check Results'),
          ),
        ],
      ),
    );
  }
}

class ResultsDisplayPage extends StatelessWidget {
  final String studentName;
  final String admissionNumber;
  final List<dynamic> results;

  const ResultsDisplayPage({
    super.key,
    required this.studentName,
    required this.admissionNumber,
    required this.results,
  });

  double _scoreOf(dynamic item) {
    final score = item['score'];
    return score is num ? score.toDouble() : 0.0;
  }

  Widget _metricChip(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .10), borderRadius: BorderRadius.circular(24)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: Colors.white),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Results'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(21),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF292331), Color(0xFF17263A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('STUDENT PERFORMANCE', style: TextStyle(color: Color(0xFFEC82B2), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                const SizedBox(height: 12),
                Text(
                  studentName.isEmpty ? 'Student' : studentName,
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text('Admission Number: $admissionNumber', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 13),
                Row(children: [
                  _metricChip(Icons.menu_book_rounded, '${results.length} subjects'),
                  const SizedBox(width: 8),
                  _metricChip(Icons.calendar_today_rounded, '${terms.length} terms'),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final term in terms) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      term,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFEC82B2),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      groupedResults[term]!.isEmpty
                          ? 'No marks available'
                          : 'Average: ${(groupedResults[term]!.fold<double>(0, (sum, item) => sum + _scoreOf(item)) / groupedResults[term]!.length).toStringAsFixed(1)}%',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Divider(height: 22),
                    for (final item in groupedResults[term]!)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          item['subject']?.toString() ?? 'Subject',
                        ),
                        subtitle: Text(
                          item['examName']?.toString() ?? '',
                        ),
                        trailing: Text(
                          _scoreOf(item).toStringAsFixed(0),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF579BFA),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
