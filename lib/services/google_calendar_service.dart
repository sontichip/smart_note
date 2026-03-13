import 'package:googleapis/calendar/v3.dart' as calendar;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:extension_google_sign_in_as_googleapis_auth/extension_google_sign_in_as_googleapis_auth.dart';
import '../models/task.dart';

class GoogleCalendarService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [calendar.CalendarApi.calendarScope],
  );

  Future<calendar.CalendarApi?> _getCalendarApi() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently() ?? await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final authClient = await _googleSignIn.authenticatedClient();
    if (authClient == null) return null;

    return calendar.CalendarApi(authClient);
  }

  Future<String?> addToGoogleCalendar(Task task) async {
    try {
      final calendarApi = await _getCalendarApi();
      if (calendarApi == null) return null;

      String detailedDescription = "📝 Mô tả: ${task.description}\n"
          "🏷️ Thể loại: ${task.category}\n";
      
      if (task.imageUrl != null) {
        detailedDescription += "🖼️ Ảnh đính kèm: ${task.imageUrl}\n";
      }
      
      detailedDescription += "\n--- Được đồng bộ từ Smart Note ---";

      final event = calendar.Event()
        ..summary = "📚 [${task.category}] ${task.title}"
        ..description = detailedDescription
        ..start = (calendar.EventDateTime()
          ..dateTime = task.dueDate.toUtc()
          ..timeZone = "UTC")
        ..end = (calendar.EventDateTime()
          ..dateTime = task.dueDate.add(const Duration(hours: 1)).toUtc()
          ..timeZone = "UTC");

      if (task.isRecurring && task.recurrenceRule == 'weekly') {
        event.recurrence = ["RRULE:FREQ=WEEKLY"];
      }

      final createdEvent = await calendarApi.events.insert(event, "primary");
      return createdEvent.id;
    } catch (e) {
      print('Error adding to Google Calendar: $e');
      return null;
    }
  }

  Future<void> deleteFromGoogleCalendar(String eventId) async {
    try {
      final calendarApi = await _getCalendarApi();
      if (calendarApi == null) return;
      await calendarApi.events.delete("primary", eventId);
    } catch (e) {
      print('Error deleting from Google Calendar: $e');
    }
  }
}
