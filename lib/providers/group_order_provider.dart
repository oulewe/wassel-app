import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/group_order_model.dart';

class GroupOrderProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  
  GroupOrderSession? _currentSession;
  List<GroupOrderParticipant> _participants = [];
  bool _isLoading = false;

  GroupOrderSession? get currentSession => _currentSession;
  List<GroupOrderParticipant> get participants => _participants;
  bool get isLoading => _isLoading;
  double get totalAmount => _participants.fold(0, (sum, p) => sum + p.subtotal);
  int get participantCount => _participants.length;

  // إنشاء جلسة طلب جماعي جديدة
  Future<String?> createGroupOrder({
    required String hostUserId,
    required String restaurantId,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // إنشاء كود عشوائي مكون من 6 أحرف
      final sessionCode = _generateSessionCode();
      
      final response = await supabase.from('group_orders').insert({
        'host_user_id': hostUserId,
        'restaurant_id': restaurantId,
        'session_code': sessionCode,
        'status': 'active',
        'expires_at': DateTime.now().add(const Duration(minutes: 60)).toIso8601String(),
      }).select().single();

      _currentSession = GroupOrderSession.fromJson(response);
      
      // إضافة المنشئ كمشارك أول
      await joinGroupOrder(
        sessionCode: sessionCode,
        userId: hostUserId,
        userName: 'المنظم',
      );
      
      return sessionCode;
    } catch (e) {
      print('Error creating group order: MRUe');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // الانضمام إلى جلسة طلب جماعي
  Future<bool> joinGroupOrder({
    required String sessionCode,
    required String userId,
    required String userName,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      // البحث عن الجلسة
      final session = await supabase
          .from('group_orders')
          .select()
          .eq('session_code', sessionCode)
          .eq('status', 'active')
          .maybeSingle();

      if (session == null) {
        throw Exception('الرمز غير صحيح أو انتهت صلاحية الجلسة');
      }

      _currentSession = GroupOrderSession.fromJson(session);

      // التحقق من عدم الانضمام مسبقاً
      final existing = await supabase
          .from('group_order_participants')
          .select()
          .eq('group_order_id', _currentSession!.id)
          .eq('user_id', userId)
          .maybeSingle();

      if (existing != null) {
        return true; // موجود مسبقاً
      }

      // إضافة المشارك
      await supabase.from('group_order_participants').insert({
        'group_order_id': _currentSession!.id,
        'user_id': userId,
        'user_name': userName,
        'items': [],
        'subtotal': 0,
      });

      await _loadParticipants();
      return true;
    } catch (e) {
      print('Error joining group order: MRUe');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // إضافة عنصر لمشارك
  Future<bool> addItemToParticipant({
    required String userId,
    required Map<String, dynamic> item,
  }) async {
    try {
      final participant = _participants.firstWhere((p) => p.userId == userId);
      final newItems = [...participant.items, item];
      final newSubtotal = newItems.fold(0.0, (sum, i) => sum + (i['price'] as num).toDouble());

      await supabase
          .from('group_order_participants')
          .update({
            'items': newItems,
            'subtotal': newSubtotal,
          })
          .eq('id', participant.id);

      await _loadParticipants();
      return true;
    } catch (e) {
      print('Error adding item: MRUe');
      return false;
    }
  }

  // تحديث حالة الجاهزية
  Future<void> toggleReady(String userId) async {
    try {
      final participant = _participants.firstWhere((p) => p.userId == userId);
      
      await supabase
          .from('group_order_participants')
          .update({'is_ready': !participant.isReady})
          .eq('id', participant.id);

      await _loadParticipants();
    } catch (e) {
      print('Error toggling ready: MRUe');
    }
  }

  // إغلاق الجلسة وتأكيد الطلب
  Future<bool> closeAndConfirm() async {
    if (_currentSession == null) return false;

    try {
      await supabase
          .from('group_orders')
          .update({
            'status': 'closed',
            'closed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', _currentSession!.id);

      _currentSession = null;
      _participants = [];
      notifyListeners();
      return true;
    } catch (e) {
      print('Error closing group order: MRUe');
      return false;
    }
  }

  // تحميل المشاركين
  Future<void> _loadParticipants() async {
    if (_currentSession == null) return;

    final response = await supabase
        .from('group_order_participants')
        .select()
        .eq('group_order_id', _currentSession!.id);

    _participants = response.map((json) => GroupOrderParticipant.fromJson(json)).toList();
    notifyListeners();
  }

  // توليد كود عشوائي
  String _generateSessionCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    return String.fromCharCodes(Iterable.generate(6, (_) => chars.codeUnitAt(DateTime.now().microsecondsSinceEpoch % chars.length)));
  }

  // مسح الجلسة الحالية
  void clearSession() {
    _currentSession = null;
    _participants = [];
    notifyListeners();
  }
}
