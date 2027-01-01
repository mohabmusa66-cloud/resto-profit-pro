import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class MenuRecipesScreen extends StatefulWidget {
  final AppState state;
  final bool readOnlyPriceList;
  const MenuRecipesScreen({
    super.key,
    required this.state,
    this.readOnlyPriceList = false,
  });

  @override
  State<MenuRecipesScreen> createState() => _MenuRecipesScreenState();
}

class _MenuRecipesScreenState extends State<MenuRecipesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: widget.readOnlyPriceList ? 1 : 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    if (widget.readOnlyPriceList) {
      return _MenuListTab(state: widget.state, readOnly: true);
    }

    return Column(
      children: [
        Container(
          color: AppTheme.primaryDark,
          child: TabBar(
            controller: _tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppTheme.accent,
            tabs: [
              Tab(
                icon: const Icon(Icons.restaurant_menu, size: 18),
                text: isAr ? 'أصناف المنيو والوصفات' : 'Menu & Recipes',
              ),
              Tab(
                icon: const Icon(Icons.inventory_2, size: 18),
                text: isAr ? 'المواد الخام والمخزون' : 'Ingredients & Stock',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _MenuListTab(state: widget.state, readOnly: false),
              _IngredientsTab(state: widget.state),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuListTab extends StatelessWidget {
  final AppState state;
  final bool readOnly;
  const _MenuListTab({required this.state, required this.readOnly});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final ingMap = state.ingredientMap;

    return Scaffold(
      floatingActionButton: readOnly
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showMenuDialog(context, state),
              icon: const Icon(Icons.add),
              label: Text(isAr ? 'إضافة صنف' : 'Add Item'),
            ),
      body: state.menuItems.isEmpty
          ? Center(
              child: Text(isAr ? 'لا توجد أصناف في المنيو' : 'No menu items'),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: state.menuItems.length,
              itemBuilder: (ctx, i) {
                final item = state.menuItems[i];
                final cost = item.calculateUnitCost(ingMap);
                final profit = item.sellingPrice - cost;
                final foodCostPct = item.sellingPrice > 0
                    ? (cost / item.sellingPrice) * 100
                    : 0.0;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.12),
                      child: const Icon(Icons.fastfood, color: AppTheme.primary),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text(
                          PnLEngine.formatMoney(item.sellingPrice, c),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                    subtitle: readOnly
                        ? Text(item.category)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                '${item.category} • ${isAr ? 'التكلفة:' : 'Cost:'} ${PnLEngine.formatMoney(cost, c)} (${foodCostPct.toStringAsFixed(1)}%)',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${isAr ? 'صافي ربح القطعة:' : 'Unit Profit:'} ${PnLEngine.formatMoney(profit, c)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: profit >= 0
                                      ? AppTheme.profitGreen
                                      : AppTheme.lossRed,
                                ),
                              ),
                            ],
                          ),
                    trailing: readOnly
                        ? null
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: isAr
                                    ? 'تعديل الاسم والسعر والوصفة'
                                    : 'Edit Name, Price & Recipe',
                                icon: const Icon(Icons.edit_outlined,
                                    color: AppTheme.primary),
                                onPressed: () => _showMenuDialog(context, state,
                                    existing: item),
                              ),
                              IconButton(
                                tooltip: isAr ? 'حذف' : 'Delete',
                                icon: const Icon(Icons.delete_outline,
                                    color: AppTheme.lossRed),
                                onPressed: () => state.deleteMenuItem(item.id),
                              ),
                            ],
                          ),
                  ),
                );
              },
            ),
    );
  }

  void _showMenuDialog(BuildContext context, AppState state,
      {MenuItem? existing}) {
    final isAr = state.isAr;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final catCtrl = TextEditingController(
        text: existing?.category ?? StorageService.kosharyCategories.first);
    final priceCtrl = TextEditingController(
        text: existing != null ? existing.sellingPrice.toString() : '');
    final packCtrl = TextEditingController(
        text: existing != null ? existing.packagingCost.toString() : '5');
    final wasteCtrl = TextEditingController(
        text: existing != null ? existing.wastePercent.toString() : '3');
    final manualCostCtrl = TextEditingController(
        text: existing != null ? existing.manualCostOverride.toString() : '0');
    final List<RecipeComponent> recipe =
        existing != null ? List.from(existing.recipe) : [];
    bool isAvailable = existing?.isAvailable ?? true;
    int? selectedButtonColor = existing?.buttonColorValue;
    int? selectedTextColor = existing?.textColorValue;
    String selectedFontStyle = existing?.fontStyleType ?? 'bold';

    const bgPresets = <int?>[
      null, // Default white
      0xFFFFF3E0, // Warm Cream/Orange
      0xFFE8F5E9, // Soft Green
      0xFFE3F2FD, // Soft Blue
      0xFFFCE4EC, // Soft Pink
      0xFFFFF8E1, // Soft Gold
      0xFFF3E5F5, // Soft Purple
      0xFF1E293B, // Dark Slate
      0xFF0F766E, // Deep Teal
      0xFFB91C1C, // Deep Red
      0xFFD97706, // Rich Amber
    ];

    const textPresets = <int?>[
      null, // Default dark
      0xFFFFFFFF, // White
      0xFF0F766E, // Teal
      0xFF1E3A8A, // Navy
      0xFFB91C1C, // Red
      0xFFB45309, // Amber/Gold
      0xFF6B21A8, // Purple
      0xFF1E293B, // Charcoal
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final ingMap = state.ingredientMap;
          double recipeCost = 0;
          for (final r in recipe) {
            recipeCost += (ingMap[r.ingredientId]?.costPerUnit ?? 0) * r.quantity;
          }
          final base = recipe.isNotEmpty
              ? recipeCost
              : (double.tryParse(manualCostCtrl.text) ?? 0);
          final waste = double.tryParse(wasteCtrl.text) ?? 0;
          final pack = double.tryParse(packCtrl.text) ?? 0;
          final totalCost = base * (1 + waste / 100) + pack;
          final targetRatio =
              (state.settings.targetFoodCostPercent / 100).clamp(0.1, 0.9);
          final suggestedPrice = totalCost / targetRatio;

          return AlertDialog(
            title: Text(existing == null
                ? (isAr ? 'إضافة صنف للمنيو' : 'Add Menu Item')
                : (isAr ? 'تعديل الصنف والوصفة' : 'Edit Menu Item')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                        labelText: isAr ? 'اسم الصنف' : 'Item Name'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: StorageService.kosharyCategories
                            .contains(catCtrl.text)
                        ? catCtrl.text
                        : StorageService.kosharyCategories.first,
                    decoration: InputDecoration(
                        labelText: isAr ? 'القسم' : 'Category'),
                    items: StorageService.kosharyCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) catCtrl.text = v;
                    },
                  ),
                  SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAvailable
                          ? (isAr ? 'متاح للبيع في الكاشير' : 'Available on POS')
                          : (isAr ? 'متوقف مؤقتاً (غير متاح)' : 'Unavailable'),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    value: isAvailable,
                    onChanged: (v) => setS(() => isAvailable = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                              labelText: isAr ? 'سعر البيع' : 'Selling Price'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: packCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: InputDecoration(
                              labelText: isAr ? 'التغليف' : 'Packaging'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: wasteCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: InputDecoration(
                              labelText: isAr ? 'نسبة الهالك %' : 'Waste %'),
                        ),
                      ),
                      if (recipe.isEmpty) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: manualCostCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setS(() {}),
                            decoration: InputDecoration(
                                labelText:
                                    isAr ? 'تكلفة يدوية' : 'Manual Cost'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAr ? 'مكونات الوصفة:' : 'Recipe Ingredients:',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (state.ingredients.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            final first = state.ingredients.first;
                            setS(() {
                              recipe.add(RecipeComponent(
                                  ingredientId: first.id, quantity: 0.1));
                            });
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: Text(isAr ? 'مكون' : 'Add'),
                        ),
                    ],
                  ),
                  ...recipe.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final comp = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              initialValue: ingMap.containsKey(comp.ingredientId)
                                  ? comp.ingredientId
                                  : state.ingredients.first.id,
                              isExpanded: true,
                              items: state.ingredients
                                  .map((ing) => DropdownMenuItem(
                                        value: ing.id,
                                        child: Text(
                                          '${ing.name} (${ing.unit})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setS(() {
                                    recipe[idx] = RecipeComponent(
                                        ingredientId: val,
                                        quantity: comp.quantity);
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextFormField(
                              initialValue: comp.quantity.toString(),
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                  labelText: isAr ? 'الكمية' : 'Qty'),
                              onChanged: (v) {
                                final q = double.tryParse(v) ?? 0;
                                setS(() {
                                  recipe[idx] = RecipeComponent(
                                      ingredientId: comp.ingredientId,
                                      quantity: q);
                                });
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close,
                                size: 18, color: AppTheme.lossRed),
                            onPressed: () => setS(() => recipe.removeAt(idx)),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr
                              ? 'تخصيص شكل الزرار والخط (POS)'
                              : 'POS Button & Font Style',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isAr ? 'لون خلفية الزرار:' : 'Button Background:',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: bgPresets.map((cVal) {
                            final isSel = selectedButtonColor == cVal;
                            final displayColor =
                                cVal != null ? Color(cVal) : Colors.white;
                            return GestureDetector(
                              onTap: () => setS(() => selectedButtonColor = cVal),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: displayColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSel
                                        ? AppTheme.primary
                                        : Colors.grey.shade400,
                                    width: isSel ? 2.5 : 1,
                                  ),
                                ),
                                child: isSel
                                    ? Icon(
                                        Icons.check,
                                        size: 16,
                                        color: displayColor.computeLuminance() <
                                                0.4
                                            ? Colors.white
                                            : AppTheme.primary,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isAr ? 'لون الخط:' : 'Font Color:',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: textPresets.map((cVal) {
                            final isSel = selectedTextColor == cVal;
                            final displayColor =
                                cVal != null ? Color(cVal) : Colors.black87;
                            return GestureDetector(
                              onTap: () => setS(() => selectedTextColor = cVal),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: displayColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSel
                                        ? AppTheme.primary
                                        : Colors.grey.shade400,
                                    width: isSel ? 2.5 : 1,
                                  ),
                                ),
                                child: isSel
                                    ? Icon(
                                        Icons.check,
                                        size: 16,
                                        color: displayColor.computeLuminance() <
                                                0.4
                                            ? Colors.white
                                            : Colors.black,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isAr ? 'استايل الخط:' : 'Font Style:',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            ('normal', isAr ? 'عادي' : 'Normal'),
                            ('bold', isAr ? 'عريض' : 'Bold'),
                            ('italic', isAr ? 'مائل' : 'Italic'),
                            ('bold_italic', isAr ? 'عريض مائل' : 'Bold Italic'),
                          ].map((opt) {
                            final selected = selectedFontStyle == opt.$1;
                            return ChoiceChip(
                              label: Text(opt.$2,
                                  style: const TextStyle(fontSize: 11)),
                              selected: selected,
                              onSelected: (_) =>
                                  setS(() => selectedFontStyle = opt.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isAr ? 'معاينة الزرار:' : 'Button Preview:',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: selectedButtonColor != null
                                ? Color(selectedButtonColor!)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Text(
                            nameCtrl.text.trim().isEmpty
                                ? (isAr ? 'اسم الصنف' : 'Item Name')
                                : nameCtrl.text.trim(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selectedTextColor != null
                                  ? Color(selectedTextColor!)
                                  : Colors.black87,
                              fontWeight: selectedFontStyle.contains('bold')
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontStyle: selectedFontStyle.contains('italic')
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isAr ? 'التكلفة الفعلية المحسوبة:' : 'Calculated Cost:'} ${PnLEngine.formatMoney(totalCost, state.settings.currencySymbol)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${isAr ? 'السعر المقترح (عند ${state.settings.targetFoodCostPercent.toStringAsFixed(0)}% Food Cost):' : 'Suggested Price:'} ${PnLEngine.formatMoney(suggestedPrice, state.settings.currencySymbol)}',
                          style: const TextStyle(
                              fontSize: 12, color: AppTheme.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final item = MenuItem(
                    id: existing?.id ??
                        'm_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                    sellingPrice: double.tryParse(priceCtrl.text) ?? 0,
                    packagingCost: double.tryParse(packCtrl.text) ?? 0,
                    wastePercent: double.tryParse(wasteCtrl.text) ?? 0,
                    manualCostOverride:
                        double.tryParse(manualCostCtrl.text) ?? 0,
                    recipe: recipe,
                    isAvailable: isAvailable,
                    buttonColorValue: selectedButtonColor,
                    textColorValue: selectedTextColor,
                    fontStyleType: selectedFontStyle,
                  );
                  state.addOrUpdateMenuItem(item);
                  Navigator.pop(ctx);
                },
                child: Text(isAr ? 'حفظ' : 'Save'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _IngredientsTab extends StatelessWidget {
  final AppState state;
  const _IngredientsTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showIngDialog(context, state),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'إضافة خامة' : 'Add Ingredient'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: state.ingredients.length,
        itemBuilder: (ctx, i) {
          final ing = state.ingredients[i];
          final low = ing.stockQuantity <= ing.minStockAlert;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: Icon(
                Icons.egg_alt_outlined,
                color: low ? AppTheme.lossRed : AppTheme.primary,
              ),
              title: Text(ing.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${PnLEngine.formatMoney(ing.costPerUnit, c)} / ${ing.unit}  •  ${isAr ? 'المخزون:' : 'Stock:'} ${ing.stockQuantity.toStringAsFixed(1)} ${ing.unit}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (low)
                    const Icon(Icons.warning_amber,
                        color: AppTheme.lossRed, size: 20),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        _showIngDialog(context, state, existing: ing),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppTheme.lossRed),
                    onPressed: () => state.deleteIngredient(ing.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showIngDialog(BuildContext context, AppState state,
      {Ingredient? existing}) {
    final isAr = state.isAr;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final unitCtrl = TextEditingController(text: existing?.unit ?? 'كجم');
    final costCtrl = TextEditingController(
        text: existing != null ? existing.costPerUnit.toString() : '');
    final stockCtrl = TextEditingController(
        text: existing != null ? existing.stockQuantity.toString() : '10');
    final minCtrl = TextEditingController(
        text: existing != null ? existing.minStockAlert.toString() : '5');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? (isAr ? 'إضافة مادة خام' : 'Add Ingredient')
            : (isAr ? 'تعديل المادة الخام' : 'Edit Ingredient')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: isAr ? 'اسم الخامة' : 'Ingredient Name'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: InputDecoration(
                          labelText:
                              isAr ? 'الوحدة (كجم/قطعة)' : 'Unit'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: costCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'سعر الوحدة' : 'Unit Cost'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'المخزون الحالي' : 'Stock Qty'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: minCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'حد التنبيه' : 'Min Alert'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              state.addOrUpdateIngredient(
                Ingredient(
                  id: existing?.id ??
                      'ing_${DateTime.now().millisecondsSinceEpoch}',
                  name: nameCtrl.text.trim(),
                  unit: unitCtrl.text.trim(),
                  costPerUnit: double.tryParse(costCtrl.text) ?? 0,
                  stockQuantity: double.tryParse(stockCtrl.text) ?? 0,
                  minStockAlert: double.tryParse(minCtrl.text) ?? 5,
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }
}
