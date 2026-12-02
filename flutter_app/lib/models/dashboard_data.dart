class MonthlyActivityPoint {
  final String label;
  final int count;

  const MonthlyActivityPoint({
    required this.label,
    required this.count,
  });

  factory MonthlyActivityPoint.fromJson(Map<String, dynamic> json) {
    return MonthlyActivityPoint(
      label: (json['label'] ?? '').toString(),
      count: _toInt(json['count']),
    );
  }
}

class ServerActivityItem {
  final String actionLabel;
  final String details;
  final String user;
  final String time;

  const ServerActivityItem({
    required this.actionLabel,
    required this.details,
    required this.user,
    required this.time,
  });

  factory ServerActivityItem.fromJson(Map<String, dynamic> json) {
    return ServerActivityItem(
      actionLabel: (json['actionLabel'] ?? 'Aktivitas').toString(),
      details: (json['details'] ?? '').toString(),
      user: (json['user'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
    );
  }
}

class DashboardData {
  final Map<String, int> summaryCounts;
  final int activity30Days;
  final List<MonthlyActivityPoint> monthly;
  final List<ServerActivityItem> activities;

  const DashboardData({
    required this.summaryCounts,
    required this.activity30Days,
    required this.monthly,
    required this.activities,
  });

  int get totalRecords =>
      summaryCounts.values.fold(0, (sum, value) => sum + value);

  int get filledBooksCount =>
      summaryCounts.values.where((count) => count > 0).length;

  factory DashboardData.fromRaw({
    required Map<String, dynamic> summary,
    required Map<String, dynamic> dash,
  }) {
    final counts = <String, int>{};
    summary.forEach((key, value) {
      counts[key] = _toInt(value);
    });

    final rawMonthly = dash['monthly'];
    final monthlyList = rawMonthly is List
        ? rawMonthly
            .whereType<Map>()
            .map((e) => MonthlyActivityPoint.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <MonthlyActivityPoint>[];

    final rawActivity = dash['activity'];
    final activityList = rawActivity is List
        ? rawActivity
            .whereType<Map>()
            .map((e) => ServerActivityItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <ServerActivityItem>[];

    return DashboardData(
      summaryCounts: counts,
      activity30Days: _toInt(dash['activity30']),
      monthly: monthlyList,
      activities: activityList,
    );
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
