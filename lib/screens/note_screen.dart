import 'package:kioskhome/partApp/appBar.dart';
import 'package:flutter/material.dart';

class NoteItem {
  String text;
  bool checked;

  NoteItem({required this.text, this.checked = false});
}

class NoteEditScreen extends StatefulWidget {
  final String initialContent;
  final ValueChanged<String> onSave;

  const NoteEditScreen({
    super.key,
    required this.initialContent,
    required this.onSave,
  });

  @override
  State<NoteEditScreen> createState() => _NoteEditScreenState();
}

class _NoteEditScreenState extends State<NoteEditScreen> {
  late List<NoteItem> items;
  late List<TextEditingController> controllers;
  bool _hasChanged = false;

  @override
  void initState() {
    super.initState();

    items = widget.initialContent.split('\n').map((line) {
      final trimmed = line.trim();
      bool checked = false;
      String text = trimmed;

      final regex = RegExp(r'^\[( |V)\]\s*(.*)$');
      final match = regex.firstMatch(trimmed);
      if (match != null) {
        checked = match.group(1) == 'V';
        text = match.group(2) ?? '';
      }

      return NoteItem(text: text, checked: checked);
    }).toList();

    controllers = items
        .map((e) => TextEditingController(text: e.text))
        .toList();
  }

  Future<bool> _onWillPop() async {
    if (!_hasChanged) return true;

    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bạn có chắc?'),
        content: const Text(
          'Bạn chưa lưu thay đổi. Bạn có muốn thoát mà không lưu?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Ở lại'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Thoát không lưu'),
          ),
          ElevatedButton(
            onPressed: () {
              _handleSave();
              Navigator.of(context).pop(true);
            },
            child: const Text('Lưu và thoát'),
          ),
        ],
      ),
    );

    return shouldLeave ?? false;
  }

  void _addNewItem() {
    setState(() {
      items.add(NoteItem(text: ''));
      controllers.add(TextEditingController());
      _hasChanged = true;
    });
  }

  void _removeItem(int index) {
    setState(() {
      items.removeAt(index);
      controllers[index].dispose();
      controllers.removeAt(index);
      _hasChanged = true;
    });
  }

  void _handleSave() {
    for (int i = 0; i < items.length; i++) {
      items[i].text = controllers[i].text.trim();
    }

    final savedContent = items
        .map((item) {
          final checkMark = item.checked ? 'V' : ' ';
          return '[${checkMark}] ${item.text}';
        })
        .join('\n');

    widget.onSave(savedContent);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    for (var c in controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: MinimalAppBar(
          title: const Text('Ghi chú'),
          actions: [
            IconButton(
              icon: const Icon(Icons.save, color: Colors.white),
              onPressed: _handleSave,
              tooltip: 'Lưu ghi chú',
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final controller = controllers[index];

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Checkbox(
                                value: item.checked,
                                onChanged: (value) {
                                  setState(() {
                                    item.checked = value ?? false;
                                    _hasChanged = true;
                                  });
                                },
                              ),
                              Expanded(
                                child: TextField(
                                  controller: controller,
                                  onChanged: (_) {
                                    setState(() {
                                      _hasChanged = true;
                                    });
                                  },
                                  decoration: const InputDecoration(
                                    hintText: 'Nhập ghi chú . . .',
                                    border: InputBorder.none,
                                  ),
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () => _removeItem(index),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Thêm ghi chú mới'),
                onPressed: _addNewItem,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
