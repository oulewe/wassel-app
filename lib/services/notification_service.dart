import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  Future<void> init() async {
    print('✅ تم تهيئة خدمة الإشعارات');
  }

  Future<void> showNotification({
    required String title,
    required String body,
    int id = 0,
  }) async {
    // للإصدار الحالي، سنكتفي بطباعة الإشعار في الـ console
    print('🔔 إشعار: MRUtitle - MRUbody');
  }
}
