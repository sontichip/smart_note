import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final bool isCompleted;
  final String category;
  final bool isRecurring;
  final String? recurrenceRule;
  final String? googleCalendarEventId;
  final List<DateTime> completedDates;
  final String? imageUrl;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.isCompleted = false,
    required this.category,
    this.isRecurring = false,
    this.recurrenceRule,
    this.googleCalendarEventId,
    this.completedDates = const [],
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate),
      'isCompleted': isCompleted,
      'category': category,
      'isRecurring': isRecurring,
      'recurrenceRule': recurrenceRule,
      'googleCalendarEventId': googleCalendarEventId,
      'completedDates': completedDates.map((d) => Timestamp.fromDate(d)).toList(),
      'imageUrl': imageUrl,
    };
  }

  factory Task.fromMap(String id, Map<String, dynamic> map) {
    return Task(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      dueDate: (map['dueDate'] as Timestamp).toDate(),
      isCompleted: map['isCompleted'] ?? false,
      category: map['category'] ?? 'Khác',
      isRecurring: map['isRecurring'] ?? false,
      recurrenceRule: map['recurrenceRule'],
      googleCalendarEventId: map['googleCalendarEventId'],
      completedDates: (map['completedDates'] as List? ?? [])
          .map((t) => (t as Timestamp).toDate())
          .toList(),
      imageUrl: map['imageUrl'],
    );
  }

  bool isCompletedOn(DateTime day) {
    if (!isRecurring) return isCompleted;
    return completedDates.any((d) => 
      d.year == day.year && d.month == day.month && d.day == day.day);
  }
}
