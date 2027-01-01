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
          'Cashier: ${order.cashierUsername} | ${_paymentName(order.paymentMethod)}',
          if (order.tableNumber.isNotEmpty) 'Table: ${order.tableNumber}',
          if (order.branchName.isNotEmpty) 'Branch: ${order.branchName}',
          if (order.deliveryZoneName.isNotEmpty)
            'Zone: ${order.deliveryZoneName}',
          if (order.customerName.isNotEmpty) 'Client: ${order.customerName}',
          if (order.customerPhone.isNotEmpty) 'Phone: ${order.customerPhone}',
          if (order.customerAddress.isNotEmpty) 'Addr: ${order.customerAddress}',
          if (order.driverName.isNotEmpty)
            'Driver: ${order.driverName}${order.driverPhone.isNotEmpty ? ' (${order.driverPhone})' : ''}',
          '--------------------------------',
          for (final i in order.items) ...[
            '${i.itemName} x${i.quantity} = ${i.lineTotal.toStringAsFixed(2)}',
            if (i.variations.isNotEmpty) '  * ${i.variations.join(' - ')}',
          ],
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
        socket.add([0x1B, 0x40]); // ESC/POS init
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
                      if (order.branchName.isNotEmpty)
                        pw.Text('الفرع: ${order.branchName}',
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold)),
                      if (order.deliveryZoneName.isNotEmpty)
                        pw.Text('المنطقة: ${order.deliveryZoneName}',
                            style: const pw.TextStyle(fontSize: 8)),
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
                        pw.Text(
                            'المندوب: ${order.driverName}${order.driverPhone.isNotEmpty ? ' (${order.driverPhone})' : ''}',
                            style: pw.TextStyle(
                                fontSize: 8, fontWeight: pw.FontWeight.bold)),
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
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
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
                      if (item.variations.isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 1, right: 4),
                          child: pw.Text(
                            '• ${item.variations.join(' - ')}',
                            style: const pw.TextStyle(
                                fontSize: 7, color: PdfColors.grey700),
                          ),
                        ),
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
                _pdfRow(
                    order.deliveryZoneName.isNotEmpty
                        ? 'خدمة التوصيل (${order.deliveryZoneName}):'
                        : 'خدمة التوصيل:',
                    '+ ${PnLEngine.formatMoney(order.deliveryFee, c)}',
                    8),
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
    double housingAllowance = 0,
    double transportAllowance = 0,
    required double totalBonuses,
    required double totalWithdrawals,
    required double totalDeductions,
    double totalPenalties = 0,
    List<CustomSalaryItem> customItems = const [],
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

    pw.MemoryImage? logoImg;
    if (settings.logoBase64 != null && settings.logoBase64!.isNotEmpty) {
      try {
        logoImg = pw.MemoryImage(base64Decode(settings.logoBase64!));
      } catch (_) {}
    }

    final customAdds = customItems.where((e) => e.isAddition).toList();
    final customSubs = customItems.where((e) => !e.isAddition).toList();
    final totalEarnings = baseSalary +
        housingAllowance +
        transportAllowance +
        totalBonuses +
        customAdds.fold(0.0, (s, e) => s + e.amount);
    final totalAllDeductions = totalWithdrawals +
        totalDeductions +
        totalPenalties +
        customSubs.fold(0.0, (s, e) => s + e.amount);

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
              border: pw.Border.all(color: PdfColors.teal900, width: 2.2),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                // Header with Restaurant Logo & Name
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Row(
                      children: [
                        if (logoImg != null) ...[
                          pw.ClipOval(
                            child: pw.Image(logoImg, width: 48, height: 48),
                          ),
                          pw.SizedBox(width: 10),
                        ] else ...[
                          pw.Container(
                            width: 44,
                            height: 44,
                            decoration: pw.BoxDecoration(
                              color: PdfColors.teal800,
                              shape: pw.BoxShape.circle,
                              border: pw.Border.all(
                                  color: PdfColors.amber600, width: 1.5),
                            ),
                            child: pw.Center(
                              child: pw.Text(
                                'R',
                                style: pw.TextStyle(
                                    color: PdfColors.white,
                                    fontSize: 18,
                                    fontWeight: pw.FontWeight.bold),
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 10),
                        ],
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              settings.restaurantName,
                              style: pw.TextStyle(
                                  fontSize: 20,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.teal900),
                            ),
                            pw.Text(
                                'شيك صرف راتب ومستحقات موظف (Official Salary Check)',
                                style: const pw.TextStyle(
                                    fontSize: 11, color: PdfColors.grey700)),
                          ],
                        ),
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
                              'التاريخ: ${now.day}/${now.month}/${now.year}',
                              style: const pw.TextStyle(fontSize: 10)),
                          pw.Text(
                              'رقم الشيك: #CHK-${employee.code}-${now.month}',
                              style: const pw.TextStyle(fontSize: 9)),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Divider(color: PdfColors.amber600, thickness: 1.5),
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
                            pw.Text('المستحقات والبدلات (Earnings)',
                                style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.green800)),
                            pw.Divider(),
                            _pdfRow('الراتب الأساسي:',
                                PnLEngine.formatMoney(baseSalary, c), 10.5),
                            pw.SizedBox(height: 3),
                            _pdfRow(
                                'بدل السكن:',
                                PnLEngine.formatMoney(housingAllowance, c),
                                10.5),
                            pw.SizedBox(height: 3),
                            _pdfRow(
                                'بدلات أخرى / انتقالات:',
                                PnLEngine.formatMoney(transportAllowance, c),
                                10.5),
                            pw.SizedBox(height: 3),
                            _pdfRow('الحوافز والإضافي:',
                                PnLEngine.formatMoney(totalBonuses, c), 10.5),
                            ...customAdds.map((item) => pw.Padding(
                                  padding: const pw.EdgeInsets.only(top: 3),
                                  child: _pdfRow(
                                      '${item.title}:',
                                      PnLEngine.formatMoney(item.amount, c),
                                      10.5),
                                )),
                            pw.Divider(),
                            _pdfRow(
                                'إجمالي المستحقات:',
                                PnLEngine.formatMoney(totalEarnings, c),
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
                            pw.Text('الاستقطاعات والجزاءات (Deductions)',
                                style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.red800)),
                            pw.Divider(),
                            _pdfRow(
                                'المسحوبات / السلف:',
                                PnLEngine.formatMoney(totalWithdrawals, c),
                                10.5),
                            pw.SizedBox(height: 3),
                            _pdfRow(
                                'الخصومات:',
                                PnLEngine.formatMoney(totalDeductions, c),
                                10.5),
                            pw.SizedBox(height: 3),
                            _pdfRow(
                                'الجزاءات:',
                                PnLEngine.formatMoney(totalPenalties, c),
                                10.5),
                            ...customSubs.map((item) => pw.Padding(
                                  padding: const pw.EdgeInsets.only(top: 3),
                                  child: _pdfRow(
                                      '${item.title}:',
                                      PnLEngine.formatMoney(item.amount, c),
                                      10.5),
                                )),
                            pw.Divider(),
                            _pdfRow(
                                'إجمالي الاستقطاعات:',
                                PnLEngine.formatMoney(totalAllDeductions, c),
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

  /// Print Menu Sales Report (طباعة المنيو سيلز)
  static Future<void> printMenuSalesReport({
    required List<SaleEntry> sales,
    required List<MenuItem> menuItems,
    required RestaurantSettings settings,
    required String periodLabel,
  }) async {
    final (regular, bold) = await _loadFonts();
    final doc = pw.Document();
    final c = settings.currencySymbol;
    final now = DateTime.now();

    final Map<String, ({int qty, double rev, double cost, String cat})> byItem =
        {};
    final catMap = {for (final m in menuItems) m.name: m.category};

    for (final s in sales) {
      final prev = byItem[s.itemName];
      final lineRev = (s.grossAmount - s.discountAmount).clamp(0.0, double.infinity);
      final lineCost = s.totalCostSnapshot;
      byItem[s.itemName] = (
        qty: (prev?.qty ?? 0) + s.quantity,
        rev: (prev?.rev ?? 0) + lineRev,
        cost: (prev?.cost ?? 0) + lineCost,
        cat: prev?.cat ?? (catMap[s.itemName] ?? 'أصناف'),
      );
    }

    final rows = byItem.entries.toList()
      ..sort((a, b) => b.value.rev.compareTo(a.value.rev));

    final totalQty = rows.fold(0, (sum, e) => sum + e.value.qty);
    final totalRev = rows.fold(0.0, (sum, e) => sum + e.value.rev);
    final totalCost = rows.fold(0.0, (sum, e) => sum + e.value.cost);

    pw.MemoryImage? logoImg;
    if (settings.logoBase64 != null && settings.logoBase64!.isNotEmpty) {
      try {
        logoImg = pw.MemoryImage(base64Decode(settings.logoBase64!));
      } catch (_) {}
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                children: [
                  if (logoImg != null) ...[
                    pw.ClipOval(
                      child: pw.Image(logoImg, width: 42, height: 42),
                    ),
                    pw.SizedBox(width: 10),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(settings.restaurantName,
                          style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.teal900)),
                      pw.Text('تقرير مبيعات المنيو (Menu Sales Report)',
                          style: const pw.TextStyle(fontSize: 12)),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('الفترة: $periodLabel',
                      style: pw.TextStyle(
                          fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text('تاريخ الطباعة: ${now.day}/${now.month}/${now.year}',
                      style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.teal800, thickness: 1.5),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.teal50),
                children: [
                  _cell('الصنف', bold: true),
                  _cell('القسم', bold: true),
                  _cell('الكمية', bold: true),
                  _cell('المبيعات', bold: true),
                  _cell('التكلفة', bold: true),
                  _cell('صافي الربح', bold: true),
                ],
              ),
              ...rows.map((e) {
                final profit = e.value.rev - e.value.cost;
                return pw.TableRow(
                  children: [
                    _cell(e.key),
                    _cell(e.value.cat),
                    _cell('${e.value.qty}'),
                    _cell(PnLEngine.formatMoney(e.value.rev, c)),
                    _cell(PnLEngine.formatMoney(e.value.cost, c)),
                    _cell(PnLEngine.formatMoney(profit, c)),
                  ],
                );
              }),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _cell('الإجمالي الكلي', bold: true),
                  _cell('-', bold: true),
                  _cell('$totalQty', bold: true),
                  _cell(PnLEngine.formatMoney(totalRev, c), bold: true),
                  _cell(PnLEngine.formatMoney(totalCost, c), bold: true),
                  _cell(PnLEngine.formatMoney(totalRev - totalCost, c),
                      bold: true),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      name: 'Menu_Sales_Report.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  /// Print Summary Sales Report (طباعة سامري سيلز)
  static Future<void> printSummarySalesReport({
    required PnLSummary pnl,
    required List<SaleEntry> sales,
    required RestaurantSettings settings,
    required String periodLabel,
  }) async {
    final (regular, bold) = await _loadFonts();
    final doc = pw.Document();
    final c = settings.currencySymbol;
    final now = DateTime.now();

    double cashTotal = 0;
    double cardTotal = 0;
    double walletTotal = 0;
    for (final s in sales) {
      final netLine = (s.grossAmount - s.discountAmount).clamp(0.0, double.infinity);
      if (s.paymentMethod == PaymentMethod.cash) cashTotal += netLine;
      if (s.paymentMethod == PaymentMethod.card) cardTotal += netLine;
      if (s.paymentMethod == PaymentMethod.wallet) walletTotal += netLine;
    }

    pw.MemoryImage? logoImg;
    if (settings.logoBase64 != null && settings.logoBase64!.isNotEmpty) {
      try {
        logoImg = pw.MemoryImage(base64Decode(settings.logoBase64!));
      } catch (_) {}
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Row(
                  children: [
                    if (logoImg != null) ...[
                      pw.ClipOval(
                        child: pw.Image(logoImg, width: 42, height: 42),
                      ),
                      pw.SizedBox(width: 10),
                    ],
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(settings.restaurantName,
                            style: pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.teal900)),
                        pw.Text('ملخص المبيعات والأرباح (Summary Sales)',
                            style: const pw.TextStyle(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text('الفترة: $periodLabel',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text('تاريخ الطباعة: ${now.day}/${now.month}/${now.year}',
                        style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.teal800, thickness: 1.5),
            pw.SizedBox(height: 10),

            // Sales by Channel
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.teal700),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text('المبيعات حسب القناة (Sales by Channel)',
                      style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.teal900)),
                  pw.Divider(),
                  ...SalesChannel.values.map((ch) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: _pdfRow(
                          _channelName(ch),
                          PnLEngine.formatMoney(
                              pnl.salesByChannel[ch] ?? 0, c),
                          11,
                        ),
                      )),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Sales by Payment Method
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.blueGrey400),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  pw.Text('المبيعات حسب طريقة الدفع (Payment Methods)',
                      style: pw.TextStyle(
                          fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  pw.Divider(),
                  _pdfRow('كاش (نقدي):', PnLEngine.formatMoney(cashTotal, c), 11),
                  _pdfRow('فيزا / بطاقة:', PnLEngine.formatMoney(cardTotal, c), 11),
                  _pdfRow('إنستاباي / محفظة:',
                      PnLEngine.formatMoney(walletTotal, c), 11),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // Financial Summary
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColors.teal50,
                border: pw.Border.all(color: PdfColors.teal800, width: 1.5),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _pdfRow('إجمالي المبيعات (Gross):',
                      PnLEngine.formatMoney(pnl.grossSales, c), 11),
                  _pdfRow('الخصومات:',
                      '- ${PnLEngine.formatMoney(pnl.discounts, c)}', 11),
                  if (pnl.vatCollected > 0)
                    _pdfRow('ضريبة القيمة المضافة:',
                        '- ${PnLEngine.formatMoney(pnl.vatCollected, c)}', 11),
                  if (pnl.deliveryCommissions > 0)
                    _pdfRow(
                        'عمولات تطبيقات التوصيل:',
                        '- ${PnLEngine.formatMoney(pnl.deliveryCommissions, c)}',
                        11),
                  _pdfRow('صافي المبيعات (Net Sales):',
                      PnLEngine.formatMoney(pnl.netSales, c), 12,
                      bold: true),
                  pw.Divider(),
                  _pdfRow('تكلفة الخامات والهالك (COGS):',
                      PnLEngine.formatMoney(pnl.totalCogs, c), 11),
                  _pdfRow('العمالة والأجور (Labor):',
                      PnLEngine.formatMoney(pnl.totalLabor, c), 11),
                  _pdfRow('المصاريف (إيجار/كهرباء/مياه/غاز/آجل/أخرى):',
                      PnLEngine.formatMoney(pnl.totalOpex, c), 11),
                  pw.Divider(),
                  _pdfRow(
                    pnl.isProfitable
                        ? 'صافي الربح (Net Profit):'
                        : 'صافي الخسارة (Net Loss):',
                    PnLEngine.formatMoney(pnl.netProfit, c),
                    14,
                    bold: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Summary_Sales_Report.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  /// Print Cashier Shift Closing / Z-Report (طباعة برنت تقفيل الوردية)
  static Future<void> printShiftClosingReport({
    required String cashierName,
    required int ordersCount,
    required int cancelledCount,
    required double cashSales,
    required double cardSales,
    required double walletSales,
    required double shiftExpenses,
    required double expectedCash,
    required double actualCollectedCash,
    required double variance, // positive = زيادة, negative = عجز
    required RestaurantSettings settings,
  }) async {
    final (regular, bold) = await _loadFonts();
    final doc = pw.Document();
    final c = settings.currencySymbol;
    final now = DateTime.now();
    final pageFormat = settings.printer.printerType == 'network_58mm'
        ? PdfPageFormat.roll57
        : PdfPageFormat.roll80;

    final varianceLabel = variance == 0
        ? 'مطابق تماماً'
        : (variance > 0 ? 'زيادة (+)' : 'عجز (-)');

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(10),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                settings.restaurantName,
                style: pw.TextStyle(
                    fontSize: 13, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Center(
              child: pw.Text(
                'تقرير تقفيل وردية الكاشير (Z-Report)',
                style: pw.TextStyle(
                    fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Divider(thickness: 0.8),
            pw.Text('الكاشير: $cashierName',
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text(
                'التاريخ: ${now.day}/${now.month}/${now.year} - ${now.hour}:${now.minute.toString().padLeft(2, '0')}',
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Text('عدد الطلبات: $ordersCount  |  ملغي: $cancelledCount',
                style: const pw.TextStyle(fontSize: 8.5)),
            pw.Divider(thickness: 0.8),
            _pdfRow('مبيعات الكاش:', PnLEngine.formatMoney(cashSales, c), 8.5),
            _pdfRow('مبيعات الفيزا:', PnLEngine.formatMoney(cardSales, c), 8.5),
            _pdfRow('إنستاباي / محفظة:',
                PnLEngine.formatMoney(walletSales, c), 8.5),
            pw.Divider(thickness: 0.8),
            _pdfRow('المصاريف المسددة من الدرج:',
                '- ${PnLEngine.formatMoney(shiftExpenses, c)}', 8.5),
            pw.SizedBox(height: 3),
            pw.Container(
              padding: const pw.EdgeInsets.all(4),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey200,
                borderRadius: pw.BorderRadius.circular(3),
              ),
              child: _pdfRow('المبلغ المفترض توريده:',
                  PnLEngine.formatMoney(expectedCash, c), 9,
                  bold: true),
            ),
            pw.SizedBox(height: 3),
            _pdfRow('المبلغ المحصل من الكاشير:',
                PnLEngine.formatMoney(actualCollectedCash, c), 9,
                bold: true),
            pw.SizedBox(height: 3),
            _pdfRow(
              'العجز / الزيادة ($varianceLabel):',
              PnLEngine.formatMoney(variance, c),
              9.5,
              bold: true,
            ),
            pw.Divider(thickness: 0.8),
            pw.SizedBox(height: 12),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('توقيع الكاشير: ........',
                    style: const pw.TextStyle(fontSize: 8)),
                pw.Text('توقيع المدير: ........',
                    style: const pw.TextStyle(fontSize: 8)),
              ],
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Shift_Closing_${now.day}_${now.month}.pdf',
      onLayout: (_) async => doc.save(),
    );
  }

  static pw.Widget _cell(String text, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static Future<void> printDriverSettlement({
    required DeliveryDriver driver,
    required List<PosOrder> driverOrders,
    required RestaurantSettings settings,
  }) async {
    final (regular, bold) = await _loadFonts();
    final c = settings.currencySymbol;
    final now = DateTime.now();
    final dateStr =
        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final activeOrders = driverOrders.where((o) => !o.isCancelled).toList();
    final totalCash = activeOrders
        .where((o) => o.paymentMethod == PaymentMethod.cash)
        .fold(0.0, (s, o) => s + o.grandTotal);
    final totalCard = activeOrders
        .where((o) => o.paymentMethod == PaymentMethod.card)
        .fold(0.0, (s, o) => s + o.grandTotal);
    final totalWallet = activeOrders
        .where((o) => o.paymentMethod == PaymentMethod.wallet)
        .fold(0.0, (s, o) => s + o.grandTotal);
    final totalService = activeOrders.fold(0.0, (s, o) => s + o.deliveryFee);
    final totalAll = activeOrders.fold(0.0, (s, o) => s + o.grandTotal);

    final doc = pw.Document();
    final pageFormat = settings.printer.printerType == 'network_58mm'
        ? PdfPageFormat.roll57
        : PdfPageFormat.roll80;

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(8),
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Center(
              child: pw.Text(
                settings.restaurantName,
                style:
                    pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Center(
              child: pw.Text(
                'تقفيل وردية مندوب توصيل',
                style:
                    pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 4),
            _pdfRow('المندوب:', driver.name, 8.5, bold: true),
            if (driver.phone.isNotEmpty)
              _pdfRow('الهاتف:', driver.phone, 8),
            _pdfRow('وقت التقفيل:', dateStr, 8),
            pw.Divider(thickness: 0.8),
            _pdfRow('إجمالي الأوردرات:', '${activeOrders.length} أوردر', 9,
                bold: true),
            _pdfRow('إجمالي الكاش:', PnLEngine.formatMoney(totalCash, c), 9,
                bold: true),
            _pdfRow('إجمالي الفيزا:', PnLEngine.formatMoney(totalCard, c), 9),
            if (totalWallet > 0)
              _pdfRow(
                  'إجمالي المحفظة:', PnLEngine.formatMoney(totalWallet, c), 9),
            _pdfRow(
                'إجمالي خدمة التوصيل:', PnLEngine.formatMoney(totalService, c), 9,
                bold: true),
            pw.Divider(thickness: 0.8),
            pw.Container(
              padding: const pw.EdgeInsets.all(5),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey200,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: _pdfRow(
                'إجمالي التوريد النقدي (كاش):',
                PnLEngine.formatMoney(totalCash, c),
                10,
                bold: true,
              ),
            ),
            _pdfRow(
                'الإجمالي الكلي للأوردرات:', PnLEngine.formatMoney(totalAll, c), 8.5),
            pw.Divider(thickness: 0.8),
            ...activeOrders.map(
              (o) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '#${o.orderNumber} (${o.paymentMethod == PaymentMethod.cash ? 'كاش' : (o.paymentMethod == PaymentMethod.card ? 'فيزا' : 'محفظة')}) - خدمة ${o.deliveryFee.toStringAsFixed(0)}',
                        style: const pw.TextStyle(fontSize: 7.5),
                      ),
                    ),
                    pw.Text(
                      PnLEngine.formatMoney(o.grandTotal, c),
                      style: pw.TextStyle(
                          fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.Text('RestoZone Dispatcher',
                  style: const pw.TextStyle(fontSize: 7)),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      name: 'Driver_Settlement_${driver.name}',
      onLayout: (format) async => doc.save(),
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
