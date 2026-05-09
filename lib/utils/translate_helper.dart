import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class TranslateHelper {
  // ترجمة أسماء الحالات
  static String getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'pending'.tr();
      case 'preparing':
        return 'preparing'.tr();
      case 'ready':
        return 'ready'.tr();
      case 'delivering':
        return 'delivering'.tr();
      case 'delivered':
        return 'delivered'.tr();
      case 'cancelled':
        return 'cancelled'.tr();
      default:
        return status;
    }
  }

  // الحصول على لون الحالة
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'preparing':
        return Colors.blue;
      case 'ready':
        return Colors.green;
      case 'delivering':
        return Colors.purple;
      case 'delivered':
        return Colors.teal;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // ترجمة أسماء الأدوار
  static String getRoleText(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'admin'.tr();
      case 'restaurant':
        return 'restaurant'.tr();
      case 'customer':
        return 'customer'.tr();
      case 'driver':
        return 'driver'.tr();
      default:
        return role;
    }
  }

  // تنسيق السعر مع العملة (بدون نص إضافي)
  static String formatPrice(double price) {
    return '${price.toStringAsFixed(2)} MRU';
  }

  // تنسيق السعر مع العملة والنص المترجم
  static String formatPriceWithLabel(double price) {
    return '${'total_price'.tr()}: ${price.toStringAsFixed(2)} MRU';
  }

  // تنسيق رقم الطلب (نسخة مبسطة)
  static String formatOrderId(String orderId) {
    final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;
    return '#$shortId';
  }

  // تنسيق رقم الطلب مع النص المترجم
  static String formatOrderIdWithLabel(String orderId) {
    final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;
    return '${'order_id'.tr()} #$shortId';
  }

  // تنسيق التاريخ
  static String formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (difference.inDays >= 1) {
      return '${difference.inDays} ${'days_ago'.tr()}';
    } else if (difference.inHours >= 1) {
      return '${difference.inHours} ${'hours_ago'.tr()}';
    } else if (difference.inMinutes >= 1) {
      return '${difference.inMinutes} ${'minutes_ago'.tr()}';
    } else {
      return 'just_now'.tr();
    }
  }

  // ترجمة رسائل الخطأ
  static String getErrorMessage(String errorCode) {
    switch (errorCode) {
      case 'invalid_credentials':
        return 'invalid_credentials'.tr();
      case 'email_not_confirmed':
        return 'email_not_confirmed'.tr();
      case 'network_error':
        return 'network_error'.tr();
      default:
        return 'unexpected_error'.tr();
    }
  }

  // ترجمة طرق الدفع
  static String getPaymentMethodText(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'cash'.tr();
      case 'card':
        return 'card'.tr();
      default:
        return method;
    }
  }

  // تنسيق كود التتبع للمشاركة
  static String getShareText(String orderId, double totalPrice) {
    return '${'share_order_text'.tr()}\n'
        '${'order_id'.tr()}: #${formatOrderId(orderId)}\n'
        '${'total_price'.tr()}: ${formatPrice(totalPrice)}';
  }

  // التحقق من صحة البريد الإلكتروني
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  // التحقق من صحة رقم الهاتف (موريتانيا)
  static bool isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^[0-9]{8}$');
    return phoneRegex.hasMatch(phone);
  }

  // اختصار النص الطويل
  static String truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}