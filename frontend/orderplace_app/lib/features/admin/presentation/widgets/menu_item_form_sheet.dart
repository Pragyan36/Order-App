import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/widgets/ui_components.dart';
import 'category_form_sheet.dart';

/// Bottom sheet to add or edit a menu item.
class MenuItemFormSheet extends StatefulWidget {
  const MenuItemFormSheet({
    super.key,
    required this.restaurantId,
    required this.categories,
    required this.onSaved,
    this.item,
  });

  final String restaurantId;
  final List<CategoryModel> categories;
  final VoidCallback onSaved;
  final MenuItemModel? item;

  static Future<void> show(
    BuildContext context, {
    required String restaurantId,
    required List<CategoryModel> categories,
    required VoidCallback onSaved,
    MenuItemModel? item,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MenuItemFormSheet(
        restaurantId: restaurantId,
        categories: categories,
        onSaved: onSaved,
        item: item,
      ),
    );
  }

  @override
  State<MenuItemFormSheet> createState() => _MenuItemFormSheetState();
}

class _MenuItemFormSheetState extends State<MenuItemFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _imageController = TextEditingController();
  final _repository = getIt<MenuRepository>();

  late List<CategoryModel> _categories;
  String? _categoryId;
  bool _isVegetarian = false;
  bool _isFeatured = false;
  bool _isAvailable = true;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    _categories = List.of(widget.categories);
    final item = widget.item;
    if (item != null) {
      _nameController.text = item.name;
      _descriptionController.text = item.description ?? '';
      _priceController.text = item.price.toStringAsFixed(
        item.price.truncateToDouble() == item.price ? 0 : 2,
      );
      _imageController.text = item.image ?? '';
      _categoryId = item.categoryId;
      _isVegetarian = item.isVegetarian;
      _isFeatured = item.isFeatured;
      _isAvailable = item.isAvailable;
    } else if (_categories.isNotEmpty) {
      _categoryId = _categories.first.id;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _addCategory() async {
    await CategoryFormSheet.show(
      context,
      onSaved: () async {
        final restaurantId = widget.restaurantId;
        try {
          final categories =
              await _repository.getCategories(restaurantId);
          if (!mounted) return;
          setState(() {
            _categories = categories;
            if (_categoryId == null && categories.isNotEmpty) {
              _categoryId = categories.last.id;
            }
          });
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  apiErrorMessage(e, fallback: 'Failed to refresh categories'),
                ),
              ),
            );
          }
        }
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or create a category')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final price = double.parse(_priceController.text.trim());
      final description = _descriptionController.text.trim();
      final image = _imageController.text.trim();

      if (_isEditing) {
        await _repository.updateMenuItem(
          widget.item!.id,
          categoryId: _categoryId,
          name: _nameController.text.trim(),
          description: description,
          image: image,
          price: price,
          isVegetarian: _isVegetarian,
          isFeatured: _isFeatured,
          isAvailable: _isAvailable,
        );
      } else {
        await _repository.createMenuItem(
          categoryId: _categoryId!,
          name: _nameController.text.trim(),
          price: price,
          description: description.isEmpty ? null : description,
          image: image.isEmpty ? null : image,
          isVegetarian: _isVegetarian,
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Menu item updated' : 'Menu item added'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to save menu item'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _isEditing ? 'Edit Menu Item' : 'Add Menu Item',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Menu items you add here appear for customers ordering at tables.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _categoryId,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(c.name),
                              ),
                            )
                            .toList(),
                        onChanged: _categories.isEmpty
                            ? null
                            : (value) => setState(() => _categoryId = value),
                        validator: (value) =>
                            value == null ? 'Select a category' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: IconButton.filledTonal(
                        onPressed: _addCategory,
                        tooltip: 'Add category',
                        icon: const Icon(Icons.add),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                    hintText: 'e.g. Butter Chicken',
                    prefixIcon: Icon(Icons.restaurant_outlined),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Optional short description',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Price (Rs)',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  validator: (v) {
                    final price = double.tryParse(v ?? '');
                    if (price == null || price < 0) {
                      return 'Enter a valid price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _imageController,
                  decoration: const InputDecoration(
                    labelText: 'Image URL',
                    hintText: 'Optional',
                    prefixIcon: Icon(Icons.image_outlined),
                  ),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vegetarian'),
                  value: _isVegetarian,
                  onChanged: (value) => setState(() => _isVegetarian = value),
                ),
                if (_isEditing) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Featured'),
                    value: _isFeatured,
                    onChanged: (value) => setState(() => _isFeatured = value),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Available on menu'),
                    value: _isAvailable,
                    onChanged: (value) => setState(() => _isAvailable = value),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: _isEditing ? 'Save Changes' : 'Add to Menu',
                  isLoading: _saving,
                  icon: _isEditing ? Icons.save_outlined : Icons.add_rounded,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
