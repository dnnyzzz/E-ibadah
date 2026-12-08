import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../utils/student_csv_parser.dart';
import '../../widgets/app_card.dart';

class BulkRegisterStudentsScreen extends StatefulWidget {
  const BulkRegisterStudentsScreen({super.key});

  @override
  State<BulkRegisterStudentsScreen> createState() =>
      _BulkRegisterStudentsScreenState();
}

class _BulkRegisterStudentsScreenState
    extends State<BulkRegisterStudentsScreen> {
  final List<_StudentRowDraft> _rows = [_StudentRowDraft()];
  List<String> _csvWarnings = [];
  bool _saving = false;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _addRow([StudentCsvRecord? record]) {
    setState(() {
      _rows.add(_StudentRowDraft(record: record));
      _csvWarnings = [];
    });
  }

  void _removeRow(int index) {
    final row = _rows.removeAt(index);
    row.dispose();
    setState(() {});
  }

  Future<void> _importCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final bytes = result.files.first.bytes;
      if (bytes == null) {
        throw Exception('Fail CSV tidak dapat dibaca.');
      }
      final parsed = parseStudentCsv(utf8.decode(bytes));
      if (!mounted) return;

      setState(() {
        _csvWarnings = parsed.errors;
        final emptyRows = _rows.where((row) => row.isEmpty).toList();
        _rows.removeWhere((row) => row.isEmpty);
        for (final row in emptyRows) {
          row.dispose();
        }
        for (final record in parsed.records) {
          _rows.add(_StudentRowDraft(record: record));
        }
        if (_rows.isEmpty) _rows.add(_StudentRowDraft());
      });
      if (parsed.records.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${parsed.records.length} rekod CSV ditambah.'),
        ));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membaca fail CSV: $e')),
      );
    }
  }

  Future<void> _save() async {
    final registrations = _rows
        .where((row) => !row.isEmpty)
        .map((row) => StudentCsvRecord(
              fullName: row.fullName.text,
              username: row.username.text,
              password: row.password.text,
              className: row.className.text,
            ))
        .toList();
    if (registrations.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tambah sekurang-kurangnya seorang pelajar dahulu.'),
      ));
      return;
    }

    setState(() => _saving = true);
    final result =
        await context.read<AuthService>().registerStudents(registrations);
    if (!mounted) return;
    setState(() => _saving = false);

    if (result.errors.isEmpty) {
      Navigator.of(context).pop(result.registeredCount);
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keputusan pendaftaran'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${result.registeredCount} akaun berjaya didaftarkan.'),
                const SizedBox(height: 12),
                for (final error in result.errors)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• $error'),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Kembali ke senarai'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Ramai Pelajar')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1050),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tambah beberapa pelajar secara manual atau import fail CSV.',
                      ),
                      const SizedBox(height: 8),
                      const SelectableText(
                        'Format CSV: full_name,username,password,class_name '
                        '(class_name pilihan). Contoh: '
                        'Ali bin Abu,ali01,rahsia123,Tahun 4',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _importCsv,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Pilih Fail CSV'),
                      ),
                      if (_csvWarnings.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        for (final warning in _csvWarnings)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              warning,
                              style: TextStyle(
                                color: Colors.orange.shade900,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  itemCount: _rows.length,
                  itemBuilder: (context, index) {
                    final row = _rows[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Pelajar ${index + 1}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                                if (_rows.length > 1)
                                  IconButton(
                                    tooltip: 'Buang pelajar',
                                    onPressed: _saving
                                        ? null
                                        : () => _removeRow(index),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                              ],
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _field(row.fullName, 'Nama penuh', 220),
                                _field(row.username, 'Nama pengguna', 180),
                                _field(row.password, 'Kata laluan', 180),
                                _field(row.className, 'Kelas (pilihan)', 200),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : () => _addRow(),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('Tambah Baris'),
                    ),
                    ElevatedButton(
                      onPressed: _saving || auth.isLoading ? null : _save,
                      child: _saving || auth.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Daftar Pelajar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label, double width) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: controller,
        obscureText: label == 'Kata laluan',
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}

class _StudentRowDraft {
  final TextEditingController fullName;
  final TextEditingController username;
  final TextEditingController password;
  final TextEditingController className;

  _StudentRowDraft({StudentCsvRecord? record})
      : fullName = TextEditingController(text: record?.fullName ?? ''),
        username = TextEditingController(text: record?.username ?? ''),
        password = TextEditingController(text: record?.password ?? ''),
        className = TextEditingController(text: record?.className ?? '');

  bool get isEmpty =>
      fullName.text.trim().isEmpty &&
      username.text.trim().isEmpty &&
      password.text.isEmpty &&
      className.text.trim().isEmpty;

  void dispose() {
    fullName.dispose();
    username.dispose();
    password.dispose();
    className.dispose();
  }
}
