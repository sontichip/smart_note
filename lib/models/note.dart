import 'dart:convert';
import 'dart:typed_data';

enum NoteType { text, drawing }

class Note {
  String id;
  String title;
  String content;
  DateTime modifiedTime;
  String? imagePath;
  Uint8List? drawingData;
  NoteType type;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.modifiedTime,
    this.imagePath,
    this.drawingData,
    this.type = NoteType.text,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'modifiedTime': modifiedTime.toIso8601String(),
      'imagePath': imagePath,
      'drawingData': drawingData != null ? base64Encode(drawingData!) : null,
      'type': type.index,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'],
      title: map['title'],
      content: map['content'],
      modifiedTime: DateTime.parse(map['modifiedTime']),
      imagePath: map['imagePath'],
      drawingData: map['drawingData'] != null ? base64Decode(map['drawingData']) : null,
      type: NoteType.values[map['type'] ?? 0],
    );
  }
}
