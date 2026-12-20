import 'dart:convert';

/// Pure-Dart representation of a habit row rendered inside a home-screen widget.
class WidgetHabitRow {
  const WidgetHabitRow({
    required this.id,
    required this.name,
    required this.done,
  });

  final String id;
  final String name;
  final bool done;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'done': done,
  };

  factory WidgetHabitRow.fromJson(Map<String, dynamic> json) {
    return WidgetHabitRow(
      id: json['id'] as String,
      name: json['name'] as String,
      done: json['done'] as bool,
    );
  }
}

/// Pure-Dart JSON payload shared with Android & iOS home-screen widgets.
class WidgetPayload {
  const WidgetPayload({required this.date, required this.habits});

  static const String storageKey = 'today_habits_json';
  static const String checkoffScheme = 'consistently';
  static const String checkoffHost = 'checkoff';

  final String date;
  final List<WidgetHabitRow> habits;

  int get completedCount => habits.where((WidgetHabitRow h) => h.done).length;

  int get totalCount => habits.length;

  String toJsonString() {
    return jsonEncode(<String, Object?>{
      'date': date,
      'completedCount': completedCount,
      'totalCount': totalCount,
      'habits': habits.map((WidgetHabitRow h) => h.toJson()).toList(),
    });
  }

  factory WidgetPayload.fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final rawHabits = map['habits'] as List<dynamic>;
    return WidgetPayload(
      date: map['date'] as String,
      habits: rawHabits
          .map(
            (dynamic e) => WidgetHabitRow.fromJson(e as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  /// Builds the check-off URI dispatched by native widgets.
  static Uri buildCheckoffUri({required String habitId, required String date}) {
    return Uri(
      scheme: checkoffScheme,
      host: checkoffHost,
      queryParameters: <String, String>{'habitId': habitId, 'date': date},
    );
  }

  /// Parses a check-off URI back into `(habitId, date)`, or `null` if invalid.
  static ({String habitId, String date})? parseCheckoffUri(Uri? uri) {
    if (uri == null) return null;
    if (uri.scheme != checkoffScheme || uri.host != checkoffHost) return null;
    final habitId = uri.queryParameters['habitId'];
    final date = uri.queryParameters['date'];
    if (habitId == null || habitId.isEmpty || date == null || date.isEmpty) {
      return null;
    }
    return (habitId: habitId, date: date);
  }
}
