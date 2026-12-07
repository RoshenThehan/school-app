import 'package:material_ui/material_ui.dart';
import 'dart:convert';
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
        const SnackBar(content: Text('Please enter your admission number and PIN.')),
      );
      return;
    }

    setState(() => loading = true);

    try {
      final result = await AppwriteService.checkResults(
        admissionNumber: admission,
        pin: pin,
      );

      final data = jsonDecode(result['response'] as String);

      if (!mounted) return;

      if (result['status'] != 'completed' || data['results'] is! List) {
        final rawResponse = result['response']?.toString() ?? '';
        final preview = rawResponse.length > 300
            ? rawResponse.substring(0, 300)
            : rawResponse;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 10),
            content: Text(
              'Debug: status=${result['status']}, '
              'bodyLength=${rawResponse.length}, body=$preview',
            ),
          ),
        );
        return;
      }

      final results = data['results'] as List<dynamic>;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsDisplayPage(
            studentName: data['studentName'] ?? '',
            admissionNumber: data['admissionNumber'] ?? admission,
            results: results,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to connect. Please try again later.')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Term Test Results'),
        backgroundColor: const Color(0xFF12336B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.school, size: 75, color: Color(0xFF12336B)),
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
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Verification PIN',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.lock),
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

  @override
  Widget build(BuildContext context) {
    final total = results.fold<double>(
      0,
      (sum, item) => sum + (item['score'] as num).toDouble(),
    );
    final average = results.isEmpty ? 0.0 : total / results.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Results'),
        backgroundColor: const Color(0xFF12336B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(studentName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text('Admission Number: $admissionNumber'),
          const SizedBox(height: 15),
          Text('Average: ${average.toStringAsFixed(1)}%'),
          const SizedBox(height: 15),
          for (final item in results)
            Card(
              child: ListTile(
                title: Text(item['subject']?.toString() ?? ''),
                subtitle: Text(item['examName']?.toString() ?? ''),
                trailing: Text('${item['score']}'),
              ),
            ),
        ],
      ),
    );
  }
}
