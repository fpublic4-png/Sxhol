import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:developer' as developer;

class AttendanceReportCard extends StatefulWidget {
  final String studentId;
  final String? schoolId;
  const AttendanceReportCard({super.key, required this.studentId, this.schoolId});

  @override
  _AttendanceReportCardState createState() => _AttendanceReportCardState();
}

class _AttendanceReportCardState extends State<AttendanceReportCard> {
  // 1. Set the card to be closed by default.
  bool _isExpanded = false;
  Map<DateTime, List<String>> _events = {};
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  int _totalDays = 0;
  int _presentDays = 0;
  int _absentDays = 0;
  int _leaveDays = 0;

  @override
  void initState() {
    super.initState();
    developer.log(
      'AttendanceReportCard initState for studentId: ${widget.studentId}',
      name: 'myapp.attendance_card',
    );
    _fetchAttendanceData();
  }

  Future<void> _fetchAttendanceData() async {
    developer.log(
      'Fetching attendance data for studentId: ${widget.studentId} and schoolId: ${widget.schoolId}',
      name: 'myapp.attendance_card',
    );
    if (widget.studentId.isNotEmpty) {
      try {
        Query query = FirebaseFirestore.instance.collection('attendance');
        query = query.where('studentId', isEqualTo: widget.studentId);
        
        if (widget.schoolId != null && widget.schoolId!.isNotEmpty) {
          query = query.where('schoolId', isEqualTo: widget.schoolId);
        }

        final attendanceQuery = await query.get();

        developer.log(
          'Found ${attendanceQuery.docs.length} attendance records.',
          name: 'myapp.attendance_card',
        );

        final Map<DateTime, List<String>> events = {};
        int presentDays = 0;
        int absentDays = 0;
        int leaveDays = 0;

        for (var doc in attendanceQuery.docs) {
          final data = doc.data() as Map<String, dynamic>?;
          if (data == null || data['date'] == null || data['status'] == null) {
            developer.log('Skipping invalid attendance record: ${doc.id}', name: 'myapp.attendance_card');
            continue;
          }
          final DateTime date = DateTime.parse(data['date'] as String);
          final status = data['status'] as String;
          final normalizedDate = DateTime(date.year, date.month, date.day);

          developer.log(
            'Processing record: date=$normalizedDate, status=$status',
            name: 'myapp.attendance_card',
          );

          if (events[normalizedDate] == null) {
            events[normalizedDate] = [];
          }
          events[normalizedDate]!.add(status);

          if (status == 'Present') {
            presentDays++;
          } else if (status == 'Absent') {
            absentDays++;
          } else if (status == 'Leave') {
            leaveDays++;
          }
        }

        if (mounted) {
          setState(() {
            _events = events;
            _presentDays = presentDays;
            _absentDays = absentDays;
            _leaveDays = leaveDays;
            _totalDays = presentDays + absentDays + leaveDays;
            developer.log(
              'State updated with new attendance data: $_totalDays total days',
              name: 'myapp.attendance_card',
            );
          });
        }
      } catch (e, s) {
        developer.log(
          'Error fetching attendance data',
          name: 'myapp.attendance_card',
          error: e,
          stackTrace: s,
        );
      }
    } else {
      developer.log(
        'StudentId is empty, not fetching attendance data',
        name: 'myapp.attendance_card',
        level: 900,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    developer.log(
      'Building AttendanceReportCard. Total days: $_totalDays',
      name: 'myapp.attendance_card',
    );
    return Card(
      margin: const EdgeInsets.all(16.0),
      elevation: 0,
      clipBehavior: Clip.antiAlias, // Ensures the InkWell ripple effect respects the border radius
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      // 2. Wrap the contents in an InkWell to make the whole card tappable.
      child: InkWell(
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 3. The header is now just the title, making it cleaner.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Attendance Report',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  // The redundant expand/collapse icon is removed.
                ],
              ),
              // The content below will only show if the card is expanded.
              if (_isExpanded) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatCard(
                      'Total Days',
                      _totalDays.toString(),
                      Colors.grey.shade400,
                      Colors.black,
                    ),
                    const SizedBox(width: 16),
                    _buildStatCard(
                      'Present',
                      _totalDays > 0
                          ? '${((_presentDays / _totalDays) * 100).toStringAsFixed(0)}%'
                          : '0%',
                      Colors.green,
                      Colors.green,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatCard(
                      'Absent',
                      _totalDays > 0
                          ? '${((_absentDays / _totalDays) * 100).toStringAsFixed(0)}%'
                          : '0%',
                      Colors.red,
                      Colors.red,
                    ),
                    const SizedBox(width: 16),
                    _buildStatCard(
                      'Leave',
                      _totalDays > 0
                          ? '${((_leaveDays / _totalDays) * 100).toStringAsFixed(0)}%'
                          : '0%',
                      Colors.blue,
                      Colors.blue,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TableCalendar(
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: _focusedDay,
                  availableGestures: AvailableGestures.horizontalSwipe,
                  headerStyle: const HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                  ),
                  selectedDayPredicate: (day) {
                    return isSameDay(_selectedDay, day);
                  },
                  onDaySelected: (selectedDay, focusedDay) {
                    setState(() {
                      _selectedDay = selectedDay;
                      _focusedDay = focusedDay;
                    });
                  },
                  eventLoader: (day) {
                    return _events[DateTime(day.year, day.month, day.day)] ?? [];
                  },
                  calendarBuilders: CalendarBuilders(
                    prioritizedBuilder: (context, day, focusedDay) {
                      final events =
                          _events[DateTime(day.year, day.month, day.day)] ?? [];
                      if (events.isNotEmpty) {
                        String status = events.first;
                        Color? color;
                        if (status == 'Present') {
                          color = Colors.green.shade200;
                        } else if (status == 'Absent') {
                          color = Colors.red.shade200;
                        } else if (status == 'Leave') {
                          color = Colors.blue.shade200;
                        }
                        if (color != null) {
                          return Container(
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                            margin: const EdgeInsets.all(6.0),
                            child: Center(
                              child: Text(
                                '${day.day}',
                                style: const TextStyle(color: Colors.black),
                              ),
                            ),
                          );
                        }
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color borderColor,
    Color valueColor,
  ) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8.0),
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(title, style: TextStyle(color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}
