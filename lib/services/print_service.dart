import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/app_models.dart';
import 'pnl_engine.dart';

class PrintService {
  static Future<(pw.Font, pw.Font)> _loadFonts() async {
    final regularData = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
    final boldData = await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf');
    return (pw.Font.ttf(regularData), pw.Font.ttf(boldData));
  }

  static String _channelName(SalesChannel ch) {
    switch (ch) {
      case SalesChannel.dineIn:
        return 'صالة';
      case SalesChannel.takeaway:
        return 'تيك أواي';
      case SalesChannel.delivery:
        return 'دليفري';
      case SalesChannel.callCenter:
        return 'كول سنتر';
      case SalesChannel.deliveryApp:
        return 'تطبيق توصيل';
    }
  }

  static String _paymentName(PaymentMethod pm) {
    switch (pm) {
      case PaymentMethod.cash:
        return 'كاش (نقدي)';
      case PaymentMethod.card:
        return 'فيزا / بطاقة';
      case PaymentMethod.wallet:
        return 'إنستاباي / محفظة';
    }
  }

  /// Print Cashier Receipt (supports System Print/PDF or TCP Network ESC/POS)
  static Future<String?> printPosReceipt({
    required PosOrder order,
    required RestaurantSettings settings,
  }) async {
    // If configured for network thermal printer, try sending ESC/POS over TCP
    if (settings.printer.printerType.startsWith('network_')) {
      try {
        final socket = await Socket.connect(
          settings.printer.printerIp,
          settings.printer.printerPort,
          timeout: const Duration(seconds: 3),
        );
        final lines = <String>[
          settings.restaurantName,
          settings.printer.receiptHeader,
          '--------------------------------',
          'Order #${order.orderNumber} | ${_channelName(order.channel)}',
          'Date: ${order.date.year}-${order.date.month}-${order.date.day} ${order.date.hour}:${order.date.minute.toString().padLeft(2, '0')}',
          'Cashier: ${order.cashierUsername}',
          if (order.tableNumber.isNotEmpty) 'Table: ${order.tableNumber}',
          if (order.customerName.isNotEmpty) 'Client: ${order.customerName}',
          if (order.customerPhone.isNotEmpty) 'Phone: ${order.customerPhone}',
          if (order.customerAddress.isNotEmpty) 'Addr: ${order.customerAddress}',
          '--------------------------------',
          ...order.items.map((i) =>
              '${i.itemName} x${i.quantity} = ${i.lineTotal.toStringAsFixed(2)}'),
          '--------------------------------',
          'Subtotal: ${order.subtotal.toStringAsFixed(2)}',
          if (order.discount > 0)
            'Discount: -${order.discount.toStringAsFixed(2)}',
          if (order.deliveryFee > 0)
            'Delivery: +${order.deliveryFee.toStringAsFixed(2)}',
          'TOTAL: ${order.grandTotal.toStringAsFixed(2)} ${settings.currencySymbol}',
          'Paid: ${order.paidAmount.toStringAsFixed(2)} | Change: ${order.changeAmount.toStringAsFixed(2)}',
          '--------------------------------',
          settings.printer.receiptFooter,
          '\n\n\n',
        ];
        socket.add(utf8.encode(lines.join('\n')));
        // ESC/POS cut paper
        socket.add([0x1D, 0x56, 0x41, 0x10]);
        await socket.flush();
        await socket.close();
        return null;
      } catch (_) {
        // Fallback to system print dialog if network printer unreachable
      }
    }

    final (regular, bold) = await _loadFonts();
    final doc = pw.Document();
    final c = settings.currencySymbol;
    final pageFormat = settings.printer.printerType == 'network_58mm'
        ? PdfPageFormat.roll57
        : PdfPageFormat.roll80;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(10),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  settings.restaurantName,
                  style: pw.TextStyle(
                      fontSize: 14, fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  settings.printer.receiptHeader,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.Divider(thickness: 0.8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('رقم الطلب: #${order.orderNumber}',
                      style: pw.TextStyle(
                          fontSize: 9, fontWeight: pw.FontWeight.bold)),
                  pw.Text(_channelName(order.channel),
                      style: pw.TextStyle(
                          fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              pw.Text(
                'التاريخ: ${order.date.day}/${order.date.month}/${order.date.year} - ${order.date.hour}:${order.date.minute.toString().padLeft(2, '0')}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              pw.Text('الكاشير: ${order.cashierUsername} • الدفع: ${_paymentName(order.paymentMethod)}',
                  style: const pw.TextStyle(fontSize: 8)),
              if (order.tableNumber.isNotEmpty)
                pw.Text('رقم الطاولة: ${order.tableNumber}',
                    style: pw.TextStyle(
                        fontSize: 9, fontWeight: pw.FontWeight.bold)),
              if (order.customerName.isNotEmpty ||
                  order.customerPhone.isNotEmpty)
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 3),
                  padding: const pw.EdgeInsets.all(4),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(width: 0.5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (order.customerName.isNotEmpty)
                        pw.Text('العميل: ${order.customerName}',
                            style: const pw.TextStyle(fontSize: 8)),
                      if (order.customerPhone.isNotEmpty)
                        pw.Text('هاتف: ${order.customerPhone}',
                            style: const pw.TextStyle(fontSize: 8)),
                      if (order.customerAddress.isNotEmpty)
                        pw.Text('العنوان: ${order.customerAddress}',
                            style: const pw.TextStyle(fontSize: 8)),
                      if (order.driverName.isNotEmpty)
                        pw.Text('الطيار: ${order.driverName}',
                            style: const pw.TextStyle(fontSize: 8)),
                    ],
                  ),
                ),
              pw.Divider(thickness: 0.8),
              pw.Row(
                children: [
                  pw.Expanded(
                      flex: 3,
                      child: pw.Text('الصنف',
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(
                      child: pw.Text('ك',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold))),
                  pw.Expanded(
                      flex: 2,
                      child: pw.Text('الإجمالي',
                          textAlign: pw.TextAlign.left,
                          style: pw.TextStyle(
                              fontSize: 8, fontWeight: pw.FontWeight.bold))),
                ],
              ),
              pw.SizedBox(height: 3),
              ...order.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                          flex: 3,
                          child: pw.Text(item.itemName,
                              style: const pw.TextStyle(fontSize: 8))),
                      pw.Expanded(
                          child: pw.Text('${item.quantity}',
                              textAlign: pw.TextAlign.center,
                              style: const pw.TextStyle(fontSize: 8))),
                      pw.Expanded(
                          flex: 2,
                          child: pw.Text(
                              item.lineTotal.toStringAsFixed(2),
                              textAlign: pw.TextAlign.left,
                              style: const pw.TextStyle(fontSize: 8))),
                    ],
                  ),
                ),
              ),
              pw.Divider(thickness: 0.8),
              _pdfRow('المجموع الفرعي:',
                  PnLEngine.formatMoney(order.subtotal, c), 8),
              if (order.discount > 0)
                _pdfRow('الخصم:',
                    '- ${PnLEngine.formatMoney(order.discount, c)}', 8),
              if (order.deliveryFee > 0)
                _pdfRow('خدمة التوصيل:',
                    '+ ${PnLEngine.formatMoney(order.deliveryFee, c)}', 8),
              pw.SizedBox(height: 3),
              pw.Container(
                padding: const pw.EdgeInsets.all(5),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: _pdfRow(
                  'الإجمالي المطلوب:',
                  PnLEngine.formatMoney(order.grandTotal, c),
                  10,
                  bold: true,
                ),
              ),
              pw.SizedBox(height: 3),
              _pdfRow('المدفوع:',
                  PnLEngine.formatMoney(order.paidAmount, c), 8.5),
              _pdfRow('الباقي للعميل:',
                  PnLEngine.formatMoney(order.changeAmount, c), 9,
                  bold: true),
              pw.Divider(thickness: 0.8),
              pw.Center(
                child: pw.Text(
                  settings.printer.receiptFooter,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Receipt_${order.orderNumber}.pdf',
      onLayout: (_) async => doc.save(),
    );
    return null;
  }

  /// Print Formal HR Employee Salary Check / Paycheck
  static Future<void> printSalaryCheck({
    required Employee employee,
    required double baseSalary,
    required double totalBonuses,
    required double totalWithdrawals,
    required double totalDeductions,
    required double netSalary,
    required int presentDays,
    required int lateDays,
    required int absentDays,
    required String monthLabel,
    required RestaurantSettings settings,
  }) async {
    final (regular, bold) = await _loadFonts();
    final doc = pw.Document();
    final c = settings.currencySymbol;
    final now = DateTime.now();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.teal800, width: 2),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // Header
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          settings.restaurantName,
                          style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.teal800),
                        ),
                        pw.Text('إيصال / شيك صرف راتب موظف (Salary Check)',
                            style: const pw.TextStyle(fontSize: 12)),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.teal50,
                        border: pw.Border.all(color: PdfColors.teal700),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text('عن شهر: $monthLabel',
                              style: pw.TextStyle(
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.Text(
                              'تاريخ الإصدار: ${now.day}/${now.month}/${now.year}',
                              style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
                pw.Divider(color: PdfColors.teal700, thickness: 1.5),
                pw.SizedBox(height: 10),

                // Employee Info Box
                pw.Container(
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('اسم الموظف: ${employee.name}',
                              style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold)),
                          pw.Text('الكود الوظيفي: ${employee.code}',
                              style: const pw.TextStyle(fontSize: 11)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('الوظيفة: ${employee.jobTitle}',
                              style: const pw.TextStyle(fontSize: 11)),
                          pw.Text('القسم: ${employee.department}',
                              style: const pw.TextStyle(fontSize: 11)),
                        ],
                      ),
                      pw.SizedBox(height: 6),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text('أيام الحضور: $presentDays يوم',
                              style: const pw.TextStyle(fontSize: 10)),
                          pw.Text('تأخير: $lateDays يوم',
                              style: const pw.TextStyle(fontSize: 10)),
                          pw.Text('غياب: $absentDays يوم',
                              style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 16),

                // Earnings & Deductions Table
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.green700),
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [
                            pw.Text('المستحقات (Earnings)',
                                style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.green800)),
                            pw.Divider(),
                            _pdfRow('الراتب الأساسي:',
                                PnLEngine.formatMoney(baseSalary, c), 11),
                            pw.SizedBox(height: 4),
                            _pdfRow('الحوافز والإضافي:',
                                PnLEngine.formatMoney(totalBonuses, c), 11),
                            pw.Divider(),
                            _pdfRow(
                                'إجمالي المستحقات:',
                                PnLEngine.formatMoney(
                                    baseSalary + totalBonuses, c),
                                11,
                                bold: true),
                          ],
                        ),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Expanded(
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(color: PdfColors.red700),
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                          children: [
                            pw.Text('الاستقطاعات (Deductions)',
                                style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.red800)),
                            pw.Divider(),
                            _pdfRow(
                                'المسحوبات / السلف:',
                                PnLEngine.formatMoney(totalWithdrawals, c),
                                11),
                            pw.SizedBox(height: 4),
                            _pdfRow(
                                'الخصومات والجزاءات:',
                                PnLEngine.formatMoney(totalDeductions, c),
                                11),
                            pw.Divider(),
                            _pdfRow(
                                'إجمالي الاستقطاعات:',
                                PnLEngine.formatMoney(
                                    totalWithdrawals + totalDeductions, c),
                                11,
                                bold: true),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),

                // Net Salary Check Box
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.teal50,
                    border: pw.Border.all(color: PdfColors.teal800, width: 1.5),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('صافي الراتب المستحق للصرف:',
                          style: pw.TextStyle(
                              fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      pw.Text(
                        PnLEngine.formatMoney(netSalary, c),
                        style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.teal900),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 36),

                // Signatures
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(
                      children: [
                        pw.Text('توقيع الموظف المستلم',
                            style: const pw.TextStyle(fontSize: 11)),
                        pw.SizedBox(height: 24),
                        pw.Text('.................................'),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Text('اعتماد الموارد البشرية (HR)',
                            style: const pw.TextStyle(fontSize: 11)),
                        pw.SizedBox(height: 24),
                        pw.Text('.................................'),
                      ],
                    ),
                    pw.Column(
                      children: [
                        pw.Text('اعتماد المدير العام (Admin)',
                            style: const pw.TextStyle(fontSize: 11)),
                        pw.SizedBox(height: 24),
                        pw.Text('.................................'),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Salary_Check_${employee.code}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  static pw.Widget _pdfRow(String label, String val, double size,
      {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                fontSize: size,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(val,
            style: pw.TextStyle(
                fontSize: size,
                fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );
  }
}
