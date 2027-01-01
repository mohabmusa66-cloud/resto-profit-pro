import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class _GuideSection {
  final String title;
  final IconData icon;
  final Color color;
  final List<({String button, String desc})> items;

  const _GuideSection({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });
}

class UserGuideScreen extends StatefulWidget {
  const UserGuideScreen({super.key});

  @override
  State<UserGuideScreen> createState() => _UserGuideScreenState();
}

class _UserGuideScreenState extends State<UserGuideScreen> {
  String _query = '';

  static const List<_GuideSection> _sections = [
    _GuideSection(
      title: '1. تسجيل الدخول والصلاحيات',
      icon: Icons.lock_person,
      color: AppTheme.primary,
      items: [
        (
          button: 'أدمن عام (Super Admin)',
          desc:
              'صلاحية كاملة على جميع الشاشات: لوحة التحكم، قائمة P&L، المنيو والخامات، HR، سجل الأوردرات، الإعدادات، وإنشاء المستخدمين.'
        ),
        (
          button: 'أدمن فرعي (Sub-Admin)',
          desc:
              'حساب إداري بصلاحيات محددة يختارها الأدمن العام فقط (مثل: رؤية الـ P&L أو تعديل المنيو أو عرض الأوردرات بدون حذف).'
        ),
        (
          button: 'كاشير / كول سنتر (User)',
          desc:
              'يفتح شاشة الكاشير (POS)، الهالك والمصروف النثري، وقائمة الأسعار فقط دون كشف أرباح المالك أو الرواتب.'
        ),
        (
          button: 'مسؤول الموارد البشرية (HR)',
          desc:
              'يدير الموظفين، الحضور والانصراف، المسحوبات والخصومات والجزاءات والحوافز، وطباعة شيك الراتب.'
        ),
        (
          button: 'زر Copyright (حقوق الملكية)',
          desc:
              'موجود في واجهة الدخول، ويعرض بيانات الصانع Mohab Musa وإصدار البرنامج وتاريخ التحديث.'
        ),
      ],
    ),
    _GuideSection(
      title: '2. لوحة التحكم الرئيسية (Dashboard)',
      icon: Icons.dashboard,
      color: Color(0xFF0F766E),
      items: [
        (
          button: 'فلتر الفترة (اليوم / أسبوع / هذا الشهر / الكل)',
          desc: 'يحدّث كل الأرقام والمؤشرات والـ P&L حسب الفترة المختارة.'
        ),
        (
          button: 'بطاقة صافي الربح / الخسارة',
          desc:
              'تعرض صافي الربح النهائي ونسبته المئوية، صافي المبيعات، وإجمالي التكاليف.'
        ),
        (
          button: 'المؤشرات الأربعة (KPIs)',
          desc:
              'تكلفة الطعام COGS (الهدف 28%-35%)، التكلفة الأساسية Prime Cost (الهدف ≤ 65%)، تكلفة العمالة، والهالك والعمولات.'
        ),
        (
          button: 'شريط نقطة التعادل (Break-Even)',
          desc:
              'يوضح مدى اقتراب المبيعات الحالية من تغطية التكاليف الثابتة الشهرية.'
        ),
        (
          button: 'تنبيهات ذكية وتنبيه المخزون',
          desc:
              'تحذيرات تلقائية عند ارتفاع نسبة الطعام/العمالة أو انخفاض رصيد أي خامة عن حد التنبيه.'
        ),
      ],
    ),
    _GuideSection(
      title: '3. قائمة الأرباح والخسائر (P&L)',
      icon: Icons.assessment,
      color: Color(0xFF0369A1),
      items: [
        (
          button: 'زر نسخ التقرير',
          desc:
              'ينسخ التقرير المالي كاملاً بصيغة نصية جاهزة للإرسال عبر واتساب أو الإيميل.'
        ),
        (
          button: 'زر طباعة المنيو سيلز',
          desc:
              'يُصدر ملف PDF احترافي بمبيعات كل صنف (الكمية، الإيراد، التكلفة، صافي ربح الصنف).'
        ),
        (
          button: 'زر طباعة سامري سيلز',
          desc:
              'يُصدر ملخص المبيعات حسب القناة وطريقة الدفع (كاش/فيزا/محفظة) وصافي الربح.'
        ),
        (
          button: 'أزرار الإدخال السريع (+ أجور / إيجار / كهرباء / مياه / غاز / آجل / أخرى)',
          desc:
              'تسمح بإدخال أي مصروف أو فاتورة مباشرة داخل الـ P&L وتحديث صافي الربح فوراً.'
        ),
        (
          button: 'زر مزامنة رواتب HR',
          desc:
              'يرحّل رواتب الموظفين من قسم HR إلى مصاريف العمالة في الـ P&L أوتوماتيك دون تكرار.'
        ),
      ],
    ),
    _GuideSection(
      title: '4. المنيو والوصفات والمخزون',
      icon: Icons.restaurant_menu,
      color: Color(0xFFB45309),
      items: [
        (
          button: 'زر + إضافة صنف',
          desc:
              'لإضافة وجبة داخل أحد الأقسام الخمسة (كشري، طواجن، مشروبات، أصناف جانبية، حلو) مع ربط مكونات الوصفة ونسبة الهالك والتغليف.'
        ),
        (
          button: 'أزرار التعديل (✏️) والحذف (🗑️)',
          desc:
              'لتغيير اسم أي وجبة أو سعرها أو مكوناتها، وحساب السعر المقترح تلقائياً.'
        ),
        (
          button: 'تبويب المواد الخام والمخزون (+ إضافة خامة)',
          desc:
              'لإضافة أو تعديل أسعار الخامات (مثل الأرز، اللحم، الزيت)؛ وأي تغيير في سعر الخامة يحدّث تكلفة الوجبات فوراً.'
        ),
      ],
    ),
    _GuideSection(
      title: '5. شاشة الكاشير والكول سنتر وصالة (POS)',
      icon: Icons.point_of_sale,
      color: Color(0xFF15803D),
      items: [
        (
          button: 'شريط البحث السريع عن صنف',
          desc: 'ابحث باسم أي وجبة في ثانية واحدة أثناء ضغط العمل.'
        ),
        (
          button: 'القنوات الخمس (صالة / تيك أواي / دليفري / كول سنتر / تطبيقات)',
          desc:
              'عند اختيار صالة تظهر أزرار الطاولات السريعة؛ وعند اختيار كول سنتر أو دليفري يتفعل البحث التلقائي برقم الهاتف لاستدعاء اسم وعنوان العميل.'
        ),
        (
          button: 'ملاحظات المطبخ',
          desc: 'لتسجيل طلبات خاصة على الفاتورة (مثل: بدون شطة / دقة زيادة).'
        ),
        (
          button: 'شاشة الدفع والطباعة (المدفوع والباقي)',
          desc:
              'اختر طريقة الدفع (كاش/فيزا/إنستاباي) واستخدم أزرار الفئات (50/100/200/500) ليحسب الباقي تلقائياً ويطبع الريسيت.'
        ),
        (
          button: 'زر الطلبات / تقفيل الوردية (Z-Report)',
          desc:
              'يعرض مبيعات الكاش والفيزا والمحفظة. أدخل المصاريف والمبلغ المحصل ليحسب المفترض توريده والعجز/الزيادة مع زر طباعة برنت التقفيل.'
        ),
      ],
    ),
    _GuideSection(
      title: '6. سجل الأوردرات للأدمن والمصاريف والهالك',
      icon: Icons.receipt_long,
      color: Color(0xFF7C3AED),
      items: [
        (
          button: 'تبويب سجل الأوردرات',
          desc:
              'يعرض كل أوردر برقمه؛ اضغط على أي أوردر لرؤية محتوياته ووقت ضربه بالثانية، أو إلغائه من المبيعات مع كتابة سبب الإلغاء.'
        ),
        (
          button: 'تبويبات المبيعات والمصاريف والهالك',
          desc: 'لمراجعة أو إضافة أو حذف أي عملية بيع أو مصروف أو هالك.'
        ),
      ],
    ),
    _GuideSection(
      title: '7. الموارد البشرية (HR) وشيك الراتب',
      icon: Icons.badge,
      color: Color(0xFF4338CA),
      items: [
        (
          button: 'إضافة / تعديل موظف',
          desc:
              'تسجيل الاسم، الكود، الوظيفة، القسم، الراتب الأساسي، بدل السكن، وبدلات أخرى.'
        ),
        (
          button: 'الحضور والانصراف اليومي',
          desc: 'تسجيل حضور أو تأخير أو غياب كل موظف يومياً بضغطة زر.'
        ),
        (
          button: 'مسحوبات وخصومات وجزاءات وحوافز',
          desc:
              'تسجيل السلف (المسحوبات)، الخصومات، الجزاءات، والحوافز وربطها تلقائياً بصافي الراتب.'
        ),
        (
          button: 'زر طباعة شيك الراتب',
          desc:
              'يعرض شيك راتب احترافي بلوجو واسم المطعم وكل البنود (بما فيها البنود المخصصة من الإعدادات) مع طباعة PDF.'
        ),
      ],
    ),
    _GuideSection(
      title: '8. الإعدادات والحسابات والطابعة والسحابة',
      icon: Icons.settings,
      color: Color(0xFF334155),
      items: [
        (
          button: 'إدارة الحسابات والصلاحيات وتغيير الباسورد (🔑)',
          desc:
              'إنشاء حسابات جديدة وتحديد صلاحيات كل مستخدم بدقة، وتغيير كلمة مرور الأدمن أو أي مستخدم.'
        ),
        (
          button: 'إعدادات الطابعة وزر تجربة الطباعة',
          desc:
              'تحديد طابعة النظام/PDF أو طابعة شبكة WiFi/LAN (80mm / 58mm) وتفعيل الطباعة التلقائية.'
        ),
        (
          button: 'رفع لوجو المطعم وتغيير الاسم',
          desc:
              'رفع صورة شعار من الجهاز ليظهر بجانب اسم المطعم وفي الريسيت وشيك الراتب.'
        ),
        (
          button: 'إيميل التقارير التلقائي والذاكرة السحابية',
          desc:
              'إدخال إيميل إرسال التقارير مع اختيار (يومي/أسبوعي/شهري)، وإدخال رابط السحابة للربط أونلاين والمزامنة.'
        ),
        (
          button: 'بنود إضافية لشيك الراتب',
          desc:
              'كتابة وإضافة أي بند مخصص (مثل: بدل وجبة، تأمينات) ليظهر تلقائياً في شيك راتب كل موظف.'
        ),
      ],
    ),
    _GuideSection(
      title: '9. الدسبتشر والفروع والربط عبر الإنترنت والاختلافات',
      icon: Icons.delivery_dining,
      color: Color(0xFF00897B),
      items: [
        (
          button: 'شاشة الدسبتشر (توزيع وتقفيل المناديب)',
          desc:
              'تعرض طلبات الكول سنتر والدليفري مع اسم ورقم كل مندوب لتسليم الأوردر. عند التقفيل يظهر إجمالي الأوردرات وتفصيل الكاش والفيزا والمحفظة وإجمالي خدمة التوصيل لليوم أو الكل مع طباعة البرنت.'
        ),
        (
          button: 'مناطق التوصيل الـ 10 وخدمة خاصة',
          desc:
              'في الكول سنتر والدليفري اختر المنطقة ليتم احتساب خدمة التوصيل وتوجيه الأوردر تلقائياً للفرع المختص، أو اختر "خدمة خاصة" لكتابة رسوم التوصيل يدوياً، ويمكن تعديل المناطق والرسوم من الإدارة.'
        ),
        (
          button: 'الربط عبر الإنترنت بين الفروع (Public IP)',
          desc:
              'من الإعدادات أضف فروعك وأدخل عنوان الإنترنت (IP:Port) لكل فرع وحدد بورت الاستقبال. عند إرسال أوردر من الكول سنتر يُرسل للفرع المستقبِل وتُضاف مبيعاته ويُخصم المخزون تلقائياً.'
        ),
        (
          button: 'زر الاختلافات والأجزاء (1/2، 1/4، 1/8...)',
          desc:
              'اضغط على الصنف أو زر "اختلافات" لاختيار ملاحظات التحضير أو فصل علبة واحدة باختلافاتها، واستخدم أزرار الأجزاء باللوحة الرقمية لوزن وجزء العلبة. يمكن تعديل قائمة الاختلافات من الإدارة.'
        ),
        (
          button: 'صلاحيات كابتن الصالة والطاولات المفتوحة',
          desc:
              'كابتن الصالة يفتح الترابيزات ويرسلها للتجهيز بدون تحصيل كاش، وتبقى الترابيزة مفتوحة مع إمكانية نقلها أو دمجها حتى يدخل الكاشير للتحصيل وتحويلها إلى "محاسب عليها".'
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _sections
        .map((sec) {
          if (_query.isEmpty) return sec;
          final q = _query.toLowerCase();
          final matchedItems = sec.items
              .where((i) =>
                  i.button.toLowerCase().contains(q) ||
                  i.desc.toLowerCase().contains(q))
              .toList();
          if (sec.title.toLowerCase().contains(q)) return sec;
          if (matchedItems.isEmpty) return null;
          return _GuideSection(
            title: sec.title,
            icon: sec.icon,
            color: sec.color,
            items: matchedItems,
          );
        })
        .whereType<_GuideSection>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل استخدام RestoZone الكامل'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'ابحث عن أي زرار أو ميزة (مثال: شيك الراتب، طابعة، إلغاء)...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              itemCount: filtered.length,
              itemBuilder: (ctx, idx) {
                final sec = filtered[idx];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ExpansionTile(
                    initiallyExpanded: _query.isNotEmpty || idx == 0,
                    leading: CircleAvatar(
                      backgroundColor: sec.color.withValues(alpha: 0.12),
                      child: Icon(sec.icon, color: sec.color, size: 20),
                    ),
                    title: Text(
                      sec.title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: sec.color,
                      ),
                    ),
                    children: sec.items
                        .map((item) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.arrow_left,
                                  color: AppTheme.accent),
                              title: Text(
                                item.button,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  item.desc,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
