import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:wassel_app/models/restaurant_order_model.dart';
import 'package:wassel_app/models/takeaway_order_model.dart';
import 'package:wassel_app/utils/currency_utils.dart';

class PrintService {
  
  // ==================== طباعة فاتورة A4 (للاستلام المباشر والتوصيل) ====================
  
  // طباعة فاتورة الطلب (A4) - للتوصيل
  static Future<void> printDeliveryInvoiceA4(RestaurantOrderModel order, {int? sequentialNumber}) async {
    final pdf = pw.Document();
    final orderNumber = sequentialNumber ?? order.sequentialNumber ?? _extractSequentialNumber(order.id);
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader('فاتورة طلب توصيل'),
              _buildOrderInfo(order, orderNumber),
              _buildCustomerInfo(order),
              _buildProductsTable(order.items),
              _buildTotals(order.totalPrice, hasDeliveryFee: true),
              _buildFooter(),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'delivery_invoice_${_formatOrderNumber(orderNumber)}.pdf',
    );
  }

  // طباعة فاتورة طلب استلام مباشر (A4)
  static Future<void> printTakeawayInvoiceA4(TakeawayOrderModel order, {int? sequentialNumber}) async {
    final pdf = pw.Document();
    final orderNumber = sequentialNumber ?? _extractSequentialNumber(order.id);
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _buildHeader('فاتورة استلام مباشر'),
              _buildTakeawayOrderInfo(order, orderNumber),
              _buildTakeawayProductsTable(order.items),
              _buildTotals(order.totalPrice, hasDeliveryFee: false),
              if (order.notes != null) _buildNotes(order.notes!),
              _buildFooter(),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'takeaway_invoice_${_formatOrderNumber(orderNumber)}.pdf',
    );
  }

  // ==================== طباعة إيصال حراري (Roll 80mm) ====================
  
  // طباعة إيصال طلب التوصيل (حراري)
  static Future<void> printDeliveryOrderReceipt(RestaurantOrderModel order, {int? sequentialNumber}) async {
    final pdf = pw.Document();
    final orderNumber = sequentialNumber ?? order.sequentialNumber ?? _extractSequentialNumber(order.id);
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.SizedBox(height: 10),
              pw.Text('واصل', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text('توصيل طعام', style: pw.TextStyle(fontSize: 10)),
              pw.Divider(),
              pw.SizedBox(height: 5),
              pw.Text('طلب توصيل', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              _buildReceiptRow('رقم الطلب', '#${_formatOrderNumber(orderNumber)}'),
              _buildReceiptRow('التاريخ', _formatDate(order.createdAt)),
              _buildReceiptRow('الحالة', order.getStatusText()),
              pw.Divider(),
              pw.Text('المنتجات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              ...order.items.map((item) => _buildReceiptOrderItemRow(item)),
              pw.Divider(),
              _buildReceiptRow('المجموع', CurrencyUtils.format(order.totalPrice)),
              _buildReceiptRow('رسوم التوصيل', '2.00 MRU'),
              _buildReceiptRow('الإجمالي', CurrencyUtils.format(order.totalPrice + 2.00), isBold: true),
              pw.Divider(),
              _buildReceiptRow('طريقة الدفع', order.paymentMethod == 'cash' ? 'الدفع عند الاستلام' : 'دفع إلكتروني'),
              _buildReceiptRow('العنوان', order.address),
              _buildReceiptRow('الهاتف', order.phone),
              pw.SizedBox(height: 10),
              pw.Text('شكراً لتسوقكم مع واصل', style: pw.TextStyle(fontSize: 10)),
              pw.Text('نتمنى لكم وجبة شهية', style: pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'delivery_receipt_${_formatOrderNumber(orderNumber)}.pdf',
    );
  }

  // ✅ طباعة إيصال طلب استلام مباشر (حراري) - معدل
  static Future<void> printTakeawayOrderReceipt(TakeawayOrderModel order, {int? sequentialNumber}) async {
    final pdf = pw.Document();
    final orderNumber = sequentialNumber ?? _extractSequentialNumber(order.id);
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.SizedBox(height: 10),
              pw.Text('واصل', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.Text('توصيل طعام', style: pw.TextStyle(fontSize: 10)),
              pw.Divider(),
              pw.SizedBox(height: 5),
              pw.Text('طلب استلام مباشر', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              _buildReceiptRow('رقم الطلب', '#${_formatOrderNumber(orderNumber)}'),
              _buildReceiptRow('التاريخ', _formatDate(order.createdAt)),
              if (order.customerName != null && order.customerName!.isNotEmpty)
                _buildReceiptRow('العميل', order.customerName!),
              if (order.customerPhone != null && order.customerPhone!.isNotEmpty)
                _buildPhoneOnlyRow(order.customerPhone!),
              pw.Divider(),
              pw.Text('المنتجات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              ...order.items.map((item) => _buildReceiptTakeawayItemRow(item)),
              pw.Divider(),
              _buildReceiptRow('المجموع', CurrencyUtils.format(order.totalPrice), isBold: true),
              pw.Divider(),
              _buildReceiptRow('طريقة الدفع', _getPaymentMethodDisplayName(order.paymentMethod), isBold: true),
              if (order.notes != null && order.notes!.isNotEmpty)
                _buildReceiptRow('ملاحظات', order.notes!),
              pw.SizedBox(height: 10),
              pw.Text('شكراً لتسوقكم مع واصل', style: pw.TextStyle(fontSize: 10)),
              pw.Text('نتمنى لكم وجبة شهية', style: pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'takeaway_receipt_${_formatOrderNumber(orderNumber)}.pdf',
    );
  }

  // طباعة إيصال الدفع (حراري)
  static Future<void> printPaymentReceipt({
    required String orderId,
    required String restaurantName,
    required double amount,
    required String paymentMethod,
    required String paymentStatus,
    required DateTime date,
  }) async {
    final pdf = pw.Document();
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.SizedBox(height: 10),
              pw.Text('واصل', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Text('إيصال دفع', style: pw.TextStyle(fontSize: 12)),
              pw.Divider(),
              pw.SizedBox(height: 5),
              _buildReceiptRow('رقم الطلب', '#${_formatOrderNumber(_extractSequentialNumber(orderId))}'),
              _buildReceiptRow('المطعم:', restaurantName),
              _buildReceiptRow('المبلغ:', '${amount.toStringAsFixed(2)} MRU'),
              _buildReceiptRow('طريقة الدفع:', _getPaymentMethodName(paymentMethod)),
              _buildReceiptRow('حالة الدفع:', paymentStatus),
              _buildReceiptRow('التاريخ:', _formatDate(date)),
              pw.Divider(),
              pw.SizedBox(height: 5),
              pw.Text('شكراً لتسوقك مع واصل', style: pw.TextStyle(fontSize: 10)),
              pw.Text('نتمنى لك وجبة شهية', style: pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 10),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'payment_receipt_${_formatOrderNumber(_extractSequentialNumber(orderId))}.pdf',
    );
  }

  // طباعة تقرير يومي (A4)
  static Future<void> printDailyReport({
    required DateTime date,
    required int totalOrders,
    required double totalRevenue,
    required List<Map<String, dynamic>> ordersSummary,
  }) async {
    final pdf = pw.Document();
    
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('تقرير يومي', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 5),
                    pw.Text('Wassel Food Delivery', style: pw.TextStyle(fontSize: 12)),
                    pw.SizedBox(height: 5),
                    pw.Text('التاريخ: ${date.day}/${date.month}/${date.year}', style: pw.TextStyle(fontSize: 12)),
                    pw.SizedBox(height: 10),
                    pw.Divider(),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('عدد الطلبات:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('$totalOrders طلب'),
                ],
              ),
              pw.SizedBox(height: 5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('إجمالي الإيرادات:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text(CurrencyUtils.format(totalRevenue)),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Divider(),
              pw.Text('تفاصيل الطلبات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Table(
                border: pw.TableBorder.all(),
                children: [
                  pw.TableRow(
                    children: [
                      _buildTableCell('رقم الطلب', isHeader: true),
                      _buildTableCell('المبلغ', isHeader: true, align: pw.TextAlign.center),
                      _buildTableCell('طريقة الدفع', isHeader: true, align: pw.TextAlign.center),
                      _buildTableCell('الحالة', isHeader: true, align: pw.TextAlign.center),
                    ],
                  ),
                  ...ordersSummary.map((order) => pw.TableRow(
                    children: [
                      _buildTableCell(order['id']),
                      _buildTableCell(CurrencyUtils.format(order['amount']), align: pw.TextAlign.center),
                      _buildTableCell(order['payment_method'], align: pw.TextAlign.center),
                      _buildTableCell(order['status'], align: pw.TextAlign.center),
                    ],
                  )),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(),
              pw.Center(
                child: pw.Text('تم إنشاء هذا التقرير بواسطة نظام Wassel', style: pw.TextStyle(fontSize: 8)),
              ),
            ],
          );
        },
      ),
    );
    
    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'daily_report_${date.day}_${date.month}_${date.year}.pdf',
    );
  }

  // ==================== دوال مساعدة ====================
  
  static pw.Widget _buildHeader(String title) {
    return pw.Column(
      children: [
        pw.Center(
          child: pw.Column(
            children: [
              pw.Text(title, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 5),
              pw.Text('Wassel Food Delivery', style: pw.TextStyle(fontSize: 12)),
              pw.SizedBox(height: 10),
              pw.Divider(),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildOrderInfo(RestaurantOrderModel order, int orderNumber) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 5),
        _buildInfoRow('رقم الطلب:', '#${_formatOrderNumber(orderNumber)}'),
        _buildInfoRow('التاريخ:', _formatDate(order.createdAt)),
        _buildInfoRow('الحالة:', order.getStatusText()),
        _buildInfoRow('طريقة الدفع:', order.paymentMethod == 'cash' ? 'الدفع عند الاستلام' : 'دفع إلكتروني'),
        if (order.scheduledTime != null)
          _buildInfoRow('وقت التوصيل:', '${order.scheduledTime!.day}/${order.scheduledTime!.month} الساعة ${order.scheduledTime!.hour}:${order.scheduledTime!.minute.toString().padLeft(2, '0')}'),
        pw.SizedBox(height: 10),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildTakeawayOrderInfo(TakeawayOrderModel order, int orderNumber) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 5),
        _buildInfoRow('رقم الطلب:', '#${_formatOrderNumber(orderNumber)}'),
        _buildInfoRow('التاريخ:', _formatDate(order.createdAt)),
        if (order.customerName != null)
          _buildInfoRow('العميل:', order.customerName!),
        if (order.customerPhone != null)
          _buildInfoRow('الهاتف:', order.customerPhone!),
        pw.SizedBox(height: 10),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildCustomerInfo(RestaurantOrderModel order) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('معلومات العميل', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        _buildInfoRow('رقم الهاتف:', order.phone),
        _buildInfoRow('العنوان:', order.address),
        pw.SizedBox(height: 10),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildProductsTable(List<dynamic> items) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('المنتجات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.Table(
          border: pw.TableBorder.all(),
          children: [
            pw.TableRow(
              children: [
                _buildTableCell('المنتج', isHeader: true),
                _buildTableCell('الكمية', isHeader: true, align: pw.TextAlign.center),
                _buildTableCell('السعر', isHeader: true, align: pw.TextAlign.right),
              ],
            ),
            ...items.map((item) => pw.TableRow(
              children: [
                _buildTableCell(item['name'] ?? ''),
                _buildTableCell('${item['quantity'] ?? 0}', align: pw.TextAlign.center),
                _buildTableCell(CurrencyUtils.format((item['price'] ?? 0).toDouble()), align: pw.TextAlign.right),
              ],
            )),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildTakeawayProductsTable(List<TakeawayItem> items) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('المنتجات', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.Table(
          border: pw.TableBorder.all(),
          children: [
            pw.TableRow(
              children: [
                _buildTableCell('المنتج', isHeader: true),
                _buildTableCell('الكمية', isHeader: true, align: pw.TextAlign.center),
                _buildTableCell('السعر', isHeader: true, align: pw.TextAlign.right),
              ],
            ),
            ...items.map((item) => pw.TableRow(
              children: [
                _buildTableCell(item.name),
                _buildTableCell('${item.quantity}', align: pw.TextAlign.center),
                _buildTableCell(CurrencyUtils.format(item.price), align: pw.TextAlign.right),
              ],
            )),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _buildTotals(double totalPrice, {bool hasDeliveryFee = true}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 5),
        _buildInfoRow('المجموع الفرعي:', CurrencyUtils.format(totalPrice)),
        if (hasDeliveryFee) ...[
          _buildInfoRow('رسوم التوصيل:', CurrencyUtils.format(2.00)),
          _buildInfoRow('الإجمالي:', CurrencyUtils.format(totalPrice + 2.00), isBold: true),
        ] else ...[
          _buildInfoRow('الإجمالي:', CurrencyUtils.format(totalPrice), isBold: true),
        ],
        pw.SizedBox(height: 20),
      ],
    );
  }

  static pw.Widget _buildNotes(String notes) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Divider(),
        pw.SizedBox(height: 5),
        _buildInfoRow('ملاحظات:', notes),
        pw.SizedBox(height: 10),
      ],
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(),
        pw.SizedBox(height: 10),
        pw.Center(child: pw.Text('شكراً لتسوقكم مع Wassel', style: pw.TextStyle(fontSize: 10))),
        pw.Center(child: pw.Text('للاستفسار: 12345678', style: pw.TextStyle(fontSize: 8))),
      ],
    );
  }

  static pw.Widget _buildInfoRow(String label, String value, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(value, style: isBold ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null),
        ],
      ),
    );
  }

  static pw.Widget _buildReceiptRow(String label, String value, {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Text(value, style: isBold ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null),
        ],
      ),
    );
  }

  static pw.Widget _buildPhoneOnlyRow(String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(''),
          pw.Text(value),
        ],
      ),
    );
  }

  static pw.Widget _buildReceiptOrderItemRow(Map<String, dynamic> item) {
    final name = item['name'] ?? '';
    final quantity = item['quantity'] ?? 1;
    final price = (item['price'] as num?)?.toDouble() ?? 0;
    
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('• $name', style: pw.TextStyle(fontSize: 10)),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('الكمية: $quantity', style: pw.TextStyle(fontSize: 9)),
              pw.Text('${(price * quantity).toStringAsFixed(2)} MRU', style: pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildReceiptTakeawayItemRow(TakeawayItem item) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('• ${item.name}', style: pw.TextStyle(fontSize: 10)),
        pw.Padding(
          padding: const pw.EdgeInsets.only(left: 10),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('الكمية: ${item.quantity}', style: pw.TextStyle(fontSize: 9)),
              pw.Text('${(item.price * item.quantity).toStringAsFixed(2)} MRU', style: pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildTableCell(String text, {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: isHeader ? pw.TextStyle(fontWeight: pw.FontWeight.bold) : null,
        textAlign: align,
      ),
    );
  }

  static String _formatOrderNumber(int number) {
    return number.toString().padLeft(4, '0');
  }

  static int _extractSequentialNumber(String id) {
    if (id.length >= 8) {
      final parsed = int.tryParse(id.substring(0, 8), radix: 16);
      if (parsed != null) {
        return parsed.abs() % 10000;
      }
    }
    return id.hashCode.abs() % 10000;
  }

  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  static String _getPaymentMethodName(String method) {
    switch (method) {
      case 'cash':
        return 'الدفع عند الاستلام';
      case 'bankily':
        return 'Bankily';
      case 'sedad':
        return 'Sedad';
      case 'masrivi':
        return 'Masrivi';
      case 'moov':
        return 'Moov Money';
      default:
        return method;
    }
  }

  // ✅ دالة للحصول على اسم طريقة الدفع للعرض (دعم جميع المحافظ)
  static String _getPaymentMethodDisplayName(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return 'دفع نقدي';
      case 'bankily':
        return 'Bankily';
      case 'masrivi':
        return 'Masrivi';
      case 'sedad':
        return 'Sedad';
      case 'moov':
        return 'Moov Money';
      default:
        return method;
    }
  }
}