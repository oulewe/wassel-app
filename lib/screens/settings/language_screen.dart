import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('language'.tr()),
        backgroundColor: Colors.deepOrange,
        centerTitle: true,
        elevation: 2,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 20),
          // قسم اختيار اللغة
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildLanguageTile(
                  context,
                  'العربية',
                  'ar',
                  Icons.language,
                  '🇸🇦',
                ),
                const Divider(height: 1, indent: 70),
                _buildLanguageTile(
                  context,
                  'English',
                  'en',
                  Icons.language,
                  '🇬🇧',
                ),
                const Divider(height: 1, indent: 70),
                _buildLanguageTile(
                  context,
                  'Français',
                  'fr',
                  Icons.language,
                  '🇫🇷',
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 30),
          
          // معلومات إضافية
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Colors.grey,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  'language_info'.tr(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageTile(
    BuildContext context,
    String languageName,
    String languageCode,
    IconData icon,
    String flag,
  ) {
    final isSelected = context.locale.languageCode == languageCode;
    
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isSelected ? Colors.deepOrange.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            flag,
            style: const TextStyle(fontSize: 24),
          ),
        ),
      ),
      title: Text(
        languageName,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.deepOrange : Colors.black87,
        ),
      ),
      subtitle: Text(
        'language_$languageCode'.tr(),
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      ),
      trailing: isSelected 
        ? Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: Colors.deepOrange,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.check,
              color: Colors.white,
              size: 18,
            ),
          )
        : null,
      onTap: () async {
        // تغيير اللغة
        await context.setLocale(Locale(languageCode));
        
        // عرض رسالة تأكيد
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('language_changed'.tr()),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          
          // العودة إلى الشاشة السابقة بعد تغيير اللغة
          Navigator.pop(context);
        }
      },
    );
  }
}