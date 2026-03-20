import 'package:flutter/material.dart';
import '../models/note.dart';

class NoteScreen extends StatefulWidget {
  final Note? note;

  const NoteScreen({super.key, this.note});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  late String _noteId;

  @override
  void initState() {
    super.initState();
    if (widget.note != null) {
      _noteId = widget.note!.id;
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
    } else {
      _noteId = DateTime.now().millisecondsSinceEpoch.toString();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _saveAndPop() {
    if (_titleController.text.trim().isNotEmpty || _contentController.text.trim().isNotEmpty) {
      final note = Note(
        id: _noteId,
        title: _titleController.text.trim().isEmpty ? 'Ghi chú không tiêu đề' : _titleController.text.trim(),
        content: _contentController.text,
        modifiedTime: DateTime.now(),
      );
      Navigator.of(context).pop(note);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _saveAndPop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
            onPressed: _saveAndPop,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  hintText: 'Tiêu đề',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Divider(color: Colors.transparent, height: 10),
              TextField(
                controller: _contentController,
                decoration: const InputDecoration(
                  hintText: 'Bắt đầu ghi chú...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.grey, fontSize: 18),
                ),
                maxLines: null,
                style: const TextStyle(fontSize: 18, color: Colors.black87, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
