import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/topic.dart';
import '../../services/data_service.dart';
import '../../theme.dart';
import '../../widgets/app_card.dart';

/// Admin cipta/kemas kini/padam topik pembelajaran (Wudhuk, Solat, Doa).
/// Topik perlu wujud dahulu sebelum kuiz atau multimedia boleh dikaitkan.
class ManageTopicsScreen extends StatelessWidget {
  const ManageTopicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<DataService>();

    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${data.topics.length} topik',
                  style: TextStyle(color: Colors.grey.shade600)),
              ElevatedButton.icon(
                onPressed: () => showDialog(
                    context: context,
                    builder: (_) => const _TopicEditorDialog()),
                icon: const Icon(Icons.add),
                label: const Text('Topik Baharu'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: data.topics.isEmpty
                ? const Center(
                    child: Text('Belum ada topik. Cipta satu untuk bermula.'))
                : ListView.separated(
                    itemCount: data.topics.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final t = data.topics[index];
                      return AppCard(
                        child: Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: Color(0x1A0F7A5F),
                              child: Icon(Icons.menu_book_outlined,
                                  color: AppColors.primary),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.title,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(
                                      '${t.category.label} · ${t.steps.length} langkah',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => _TopicEditorDialog(existing: t),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.redAccent),
                              onPressed: () async {
                                final ok = await context
                                    .read<DataService>()
                                    .deleteTopic(t.id);
                                if (!ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(context
                                                .read<DataService>()
                                                .errorMessage ??
                                            'Gagal memadam.')),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TopicEditorDialog extends StatefulWidget {
  final Topic? existing;
  const _TopicEditorDialog({this.existing});

  @override
  State<_TopicEditorDialog> createState() => _TopicEditorDialogState();
}

class _TopicEditorDialogState extends State<_TopicEditorDialog> {
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TopicCategory _category;
  late List<TextEditingController> _stepCtrls;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _category = e?.category ?? TopicCategory.wudhuk;
    _stepCtrls = (e?.steps.isNotEmpty == true ? e!.steps : [''])
        .map((s) => TextEditingController(text: s))
        .toList();
  }

  void _addStep() => setState(() => _stepCtrls.add(TextEditingController()));

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sila masukkan tajuk.')));
      return;
    }
    setState(() => _saving = true);
    final data = context.read<DataService>();
    final topic = Topic(
      id: widget.existing?.id ?? '',
      title: _titleCtrl.text.trim(),
      category: _category,
      description: _descCtrl.text.trim(),
      steps: _stepCtrls
          .map((c) => c.text.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      videoTitle: widget.existing?.videoTitle,
      audioTitle: widget.existing?.audioTitle,
    );

    bool ok;
    if (widget.existing == null) {
      ok = await data.addTopic(topic);
    } else {
      ok = await data.updateTopic(widget.existing!.id, topic);
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(data.errorMessage ?? 'Gagal menyimpan topik.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.existing == null ? 'Topik Baharu' : 'Edit Topik',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Tajuk Topik'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TopicCategory>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: TopicCategory.values
                    .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Penerangan'),
              ),
              const SizedBox(height: 12),
              const Text('Langkah-langkah',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Expanded(
                child: ListView.builder(
                  itemCount: _stepCtrls.length,
                  itemBuilder: (context, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _stepCtrls[i],
                            decoration: InputDecoration(
                                labelText: 'Langkah ${i + 1}', isDense: true),
                          ),
                        ),
                        if (_stepCtrls.length > 1)
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _stepCtrls.removeAt(i)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _addStep,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Langkah'),
                  ),
                  Row(
                    children: [
                      TextButton(
                          onPressed: _saving
                              ? null
                              : () => Navigator.of(context).pop(),
                          child: const Text('Batal')),
                      const SizedBox(width: 8),
                      ElevatedButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white))
                              : const Text('Simpan')),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
