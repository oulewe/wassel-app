import 'package:flutter/material.dart';

class ScheduleOrderScreen extends StatefulWidget {
  final Function(DateTime) onTimeSelected;
  
  const ScheduleOrderScreen({super.key, required this.onTimeSelected});

  @override
  State<ScheduleOrderScreen> createState() => _ScheduleOrderScreenState();
}

class _ScheduleOrderScreenState extends State<ScheduleOrderScreen> {
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isNow = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('جدولة الطلب'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // خيار "الآن"
            Card(
              color: _isNow ? Colors.deepOrange.shade50 : null,
              child: RadioListTile(
                title: const Text('الآن', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('سيتم توصيل الطلب فوراً'),
                value: true,
                groupValue: _isNow,
                onChanged: (value) => setState(() {
                  _isNow = value!;
                }),
                activeColor: Colors.deepOrange,
              ),
            ),
            
            // خيار "لاحقاً"
            Card(
              color: !_isNow ? Colors.deepOrange.shade50 : null,
              child: RadioListTile(
                title: const Text('لاحقاً', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('اختر تاريخ ووقت التوصيل'),
                value: false,
                groupValue: _isNow,
                onChanged: (value) => setState(() {
                  _isNow = value!;
                }),
                activeColor: Colors.deepOrange,
              ),
            ),
            
            if (!_isNow) ...[
              const SizedBox(height: 24),
              // اختيار التاريخ
              ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.deepOrange),
                title: const Text('اختر التاريخ'),
                subtitle: Text('${_selectedDate.year}/${_selectedDate.month}/${_selectedDate.day}'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                  );
                  if (date != null) {
                    setState(() => _selectedDate = date);
                  }
                },
              ),
              // اختيار الوقت
              ListTile(
                leading: const Icon(Icons.access_time, color: Colors.deepOrange),
                title: const Text('اختر الوقت'),
                subtitle: Text(_selectedTime.format(context)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () async {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (time != null) {
                    setState(() => _selectedTime = time);
                  }
                },
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton(
            onPressed: () {
              if (_isNow) {
                widget.onTimeSelected(DateTime.now());
              } else {
                final scheduledTime = DateTime(
                  _selectedDate.year,
                  _selectedDate.month,
                  _selectedDate.day,
                  _selectedTime.hour,
                  _selectedTime.minute,
                );
                widget.onTimeSelected(scheduledTime);
              }
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepOrange,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('تأكيد', style: TextStyle(fontSize: 18)),
          ),
        ),
      ),
    );
  }
}