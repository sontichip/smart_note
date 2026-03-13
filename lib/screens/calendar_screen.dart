import 'dart:async';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/task.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/google_calendar_service.dart';
import '../services/weather_service.dart';
import '../services/cloudinary_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  final AuthService _auth = AuthService();
  final GoogleCalendarService _googleCalendar = GoogleCalendarService();
  final WeatherService _weatherService = WeatherService();
  final CloudinaryService _cloudinaryService = CloudinaryService();

  List<Task> _allTasks = [];
  Map<String, dynamic>? _currentWeather;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    final data = await _weatherService.fetchWeather('Hanoi');
    setState(() => _currentWeather = data);
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  List<Task> _getEventsForDay(DateTime day) {
    final normalizedDay = _normalizeDate(day);
    return _allTasks.where((task) {
      final taskDate = _normalizeDate(task.dueDate);
      if (isSameDay(taskDate, normalizedDay)) return true;
      if (task.isRecurring && task.recurrenceRule == 'weekly') {
        return task.dueDate.weekday == day.weekday && day.isAfter(taskDate);
      }
      return false;
    }).toList();
  }

  void _showAddTaskDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();
    String selectedCategory = 'Học tập';
    bool isRecurring = false;
    String? uploadedImageUrl;
    bool isUploading = false; 

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('TẠO LỊCH MỚI', style: TextStyle(color: Colors.brown, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  height: 180,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.brown[50],
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.brown[100]!),
                  ),
                  child: isUploading 
                    ? const Center(child: CircularProgressIndicator(color: Colors.brown))
                    : uploadedImageUrl != null 
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.network(uploadedImageUrl!, fit: BoxFit.cover, width: double.infinity),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.image_search, size: 50, color: Colors.brown[200]),
                            const SizedBox(height: 8),
                            const Text('Chưa có ảnh đính kèm', style: TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                ),
                
                ElevatedButton.icon(
                  onPressed: () async {
                    setDialogState(() => isUploading = true);
                    final url = await _cloudinaryService.pickAndUploadImage();
                    setDialogState(() {
                      uploadedImageUrl = url;
                      isUploading = false;
                    });
                  },
                  icon: const Icon(Icons.cloud_upload),
                  label: Text(uploadedImageUrl == null ? 'TẢI ẢNH LÊN' : 'THAY ĐỔI ẢNH'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.brown[600],
                    minimumSize: const Size(double.infinity, 45),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Tên việc / Môn học', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  items: ['Học tập', 'Deadline', 'Cá nhân', 'Khác'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setDialogState(() => selectedCategory = v!),
                  decoration: const InputDecoration(labelText: 'Phân loại', border: OutlineInputBorder()),
                ),
                ListTile(
                  title: Text("Giờ thực hiện: ${selectedTime.format(context)}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.access_time, color: Colors.brown),
                  onTap: () async {
                    final time = await showTimePicker(context: context, initialTime: selectedTime);
                    if (time != null) setDialogState(() => selectedTime = time);
                  },
                ),
                SwitchListTile(
                  title: const Text('Lặp lại hàng tuần'),
                  value: isRecurring,
                  onChanged: (v) => setDialogState(() => isRecurring = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('HỦY')),
            ElevatedButton(
              onPressed: () => _saveTask(titleController.text, descController.text, selectedCategory, selectedTime, isRecurring, uploadedImageUrl),
              child: const Text('LƯU LỊCH TRÌNH'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveTask(String title, String desc, String cat, TimeOfDay time, bool recurring, String? imageUrl) async {
    final user = _auth.currentUser;
    if (user == null || title.isEmpty) return;

    showDialog(context: context, barrierDismissible: false, builder: (c) => const Center(child: CircularProgressIndicator()));

    final dueDate = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day, time.hour, time.minute);
    final taskRef = FirebaseFirestore.instance.collection('users').doc(user.uid).collection('tasks').doc();

    final newTask = Task(
      id: taskRef.id,
      title: title,
      description: desc,
      dueDate: dueDate,
      category: cat,
      isRecurring: recurring,
      recurrenceRule: recurring ? 'weekly' : null,
      imageUrl: imageUrl,
    );

    try {
      final googleEventId = await _googleCalendar.addToGoogleCalendar(newTask);
      final finalTask = Task(
        id: newTask.id,
        title: newTask.title,
        description: newTask.description,
        dueDate: newTask.dueDate,
        category: newTask.category,
        isRecurring: newTask.isRecurring,
        recurrenceRule: newTask.recurrenceRule,
        imageUrl: newTask.imageUrl,
        googleCalendarEventId: googleEventId,
      );
      await taskRef.set(finalTask.toMap());
      await NotificationService.scheduleNotification(id: finalTask.id.hashCode, title: finalTask.title, body: finalTask.description, scheduledDate: finalTask.dueDate);
      Navigator.pop(context); Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đã đồng bộ thành công!')));
    } catch (e) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  Future<void> _deleteTask(Task task) async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).collection('tasks').doc(task.id).delete();
      if (task.googleCalendarEventId != null) {
        await _googleCalendar.deleteFromGoogleCalendar(task.googleCalendarEventId!);
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Đã xóa: ${task.title}')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Lỗi: $e')));
    }
  }

  void _toggleTaskCompletion(Task task, DateTime day) {
    final user = _auth.currentUser;
    if (user == null) return;
    if (!task.isRecurring) {
      FirebaseFirestore.instance.collection('users').doc(user.uid).collection('tasks').doc(task.id).update({'isCompleted': !task.isCompleted});
    } else {
      List<DateTime> updatedCompletedDates = List.from(task.completedDates);
      final normalizedDay = _normalizeDate(day);
      if (updatedCompletedDates.any((d) => isSameDay(d, normalizedDay))) {
        updatedCompletedDates.removeWhere((d) => isSameDay(d, normalizedDay));
      } else {
        updatedCompletedDates.add(normalizedDay);
      }
      FirebaseFirestore.instance.collection('users').doc(user.uid).collection('tasks').doc(task.id).update({'completedDates': updatedCompletedDates.map((d) => Timestamp.fromDate(d)).toList()});
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TIẾN ĐỘ HỌC TẬP'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => _auth.signOut()),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user?.uid).collection('tasks').orderBy('dueDate').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            _allTasks = snapshot.data!.docs.map((doc) => Task.fromMap(doc.id, doc.data() as Map<String, dynamic>)).toList();
          }
          final todayEvents = _getEventsForDay(_selectedDay!);
          final completedCount = todayEvents.where((t) => t.isCompletedOn(_selectedDay!)).length;
          final progress = todayEvents.isEmpty ? 0.0 : completedCount / todayEvents.length;

          return Column(
            children: [
              if (_currentWeather != null) _buildWeatherCard(),
              TableCalendar(
                firstDay: DateTime.utc(2020, 1, 1),
                lastDay: DateTime.utc(2030, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                eventLoader: _getEventsForDay,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) => setState(() { _selectedDay = selectedDay; _focusedDay = focusedDay; }),
                onFormatChanged: (format) => setState(() => _calendarFormat = format),
                onPageChanged: (focusedDay) => _focusedDay = focusedDay,
                calendarStyle: const CalendarStyle(
                  todayDecoration: BoxDecoration(color: Colors.brown, shape: BoxShape.circle),
                  selectedDecoration: BoxDecoration(color: Color(0xFF4E342E), shape: BoxShape.circle),
                  markerDecoration: BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(isSameDay(_selectedDay, DateTime.now()) ? "HÔM NAY" : DateFormat('dd/MM/yyyy').format(_selectedDay!),
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
                        Text("${(progress * 100).round()}% Hoàn thành", style: const TextStyle(fontSize: 12, color: Colors.brown)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(value: progress, backgroundColor: Colors.brown[50], color: Colors.brown, minHeight: 6),
                  ],
                ),
              ),
              const Divider(),
              Expanded(child: _buildTaskList(todayEvents)),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTaskDialog,
        label: const Text('THÊM LỊCH'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), boxShadow: [BoxShadow(color: Colors.brown.withOpacity(0.05), blurRadius: 10)]),
      child: Row(
        children: [
          Image.network('https://openweathermap.org/img/wn/${_currentWeather!['weather'][0]['icon']}@2x.png', width: 40),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("${_currentWeather!['main']['temp'].round()}°C", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(_currentWeather!['weather'][0]['description'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
          const Spacer(),
          const Text("Hanoi, VN", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.brown)),
        ],
      ),
    );
  }

  Widget _buildTaskList(List<Task> tasks) {
    if (tasks.isEmpty) {
      return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.coffee_maker_outlined, size: 80, color: Colors.brown[100]),
        const SizedBox(height: 16),
        const Text('Không có lịch trình nào', style: TextStyle(color: Colors.grey)),
      ]));
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: tasks.length,
      itemBuilder: (context, index) {
        final task = tasks[index];
        final isCompletedOnDay = task.isCompletedOn(_selectedDay!);

        return Dismissible(
          key: Key(task.id + task.dueDate.toString() + _selectedDay.toString()),
          direction: DismissDirection.endToStart,
          background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.symmetric(horizontal: 20), color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)),
          onDismissed: (_) => _deleteTask(task),
          child: Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                if (task.imageUrl != null)
                  CachedNetworkImage(
                    imageUrl: task.imageUrl!,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.brown[50], height: 200, child: const Center(child: CircularProgressIndicator())),
                    errorWidget: (context, url, error) => const SizedBox.shrink(),
                  ),
                
                ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.brown[50], shape: BoxShape.circle),
                    child: Text(DateFormat('HH:mm').format(task.dueDate), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
                  ),
                  title: Text(task.title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, decoration: isCompletedOnDay ? TextDecoration.lineThrough : null)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Row(children: [
                      if (task.isRecurring) const Icon(Icons.repeat, size: 16, color: Colors.blue),
                      if (task.isRecurring) const SizedBox(width: 4),
                      Text(task.category, style: TextStyle(color: Colors.brown[300], fontWeight: FontWeight.w600)),
                    ]),
                  ),
                  trailing: Transform.scale(
                    scale: 1.2,
                    child: Checkbox(
                      value: isCompletedOnDay,
                      activeColor: Colors.brown,
                      onChanged: (v) => _toggleTaskCompletion(task, _selectedDay!),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
