import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';
import '../../../../core/utils/format_utils.dart';
import '../../../../core/widgets/shared_widgets.dart';
import '../../../../core/widgets/food_image.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../widgets/menu_item_form_sheet.dart';
import '../widgets/category_form_sheet.dart';
import '../widgets/menu_bulk_import_sheet.dart';

class MenuManagementPage extends StatefulWidget {
  const MenuManagementPage({super.key});

  @override
  State<MenuManagementPage> createState() => _MenuManagementPageState();
}

class _MenuManagementPageState extends State<MenuManagementPage> {
  final _menuRepository = getIt<MenuRepository>();
  final _authRepository = getIt<AuthRepository>();
  List<MenuItemModel>? _items;
  List<CategoryModel> _categories = [];
  String? _restaurantId;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<String?> _resolveRestaurantId() async {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      final fromUser = authState.user?.restaurantId;
      if (fromUser != null) return fromUser;
    }
    return _authRepository.getRestaurantId();
  }

  Future<void> _loadMenu() async {
    final restaurantId = await _resolveRestaurantId();

    if (restaurantId == null) {
      setState(() {
        _error = 'No restaurant linked to your account';
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _restaurantId = restaurantId;
    });

    try {
      final results = await Future.wait([
        _menuRepository.getMenuItemsForAdmin(restaurantId),
        _menuRepository.getCategories(restaurantId),
      ]);
      if (mounted) {
        setState(() {
          _items = results[0] as List<MenuItemModel>;
          _categories = results[1] as List<CategoryModel>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = apiErrorMessage(e, fallback: 'Failed to load menu items');
          _loading = false;
        });
      }
    }
  }

  void _openAddCategory() {
    CategoryFormSheet.show(context, onSaved: _loadMenu);
  }

  void _openEditCategory(CategoryModel category) {
    CategoryFormSheet.show(
      context,
      category: category,
      onSaved: _loadMenu,
    );
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    final hasItems = category.itemCount > 0;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${category.name}?'),
        content: Text(
          hasItems
              ? 'This category has ${category.itemCount} menu item(s). '
                  'Removing it will hide the category from the menu.'
              : 'This category will be hidden from the customer menu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _menuRepository.deleteCategory(category.id);
      if (!mounted) return;
      await _loadMenu();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${category.name} removed')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to remove category'),
            ),
          ),
        );
      }
    }
  }

  void _openAddItem() {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return;

    MenuItemFormSheet.show(
      context,
      restaurantId: restaurantId,
      categories: _categories,
      onSaved: _loadMenu,
    );
  }

  void _openEditItem(MenuItemModel item) {
    final restaurantId = _restaurantId;
    if (restaurantId == null) return;

    MenuItemFormSheet.show(
      context,
      restaurantId: restaurantId,
      categories: _categories,
      item: item,
      onSaved: _loadMenu,
    );
  }

  Future<void> _deleteItem(MenuItemModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove ${item.name}?'),
        content: const Text(
          'This item will be hidden from the customer menu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _menuRepository.deleteMenuItem(item.id);
      if (!mounted) return;
      await _loadMenu();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.name} removed from menu')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              apiErrorMessage(e, fallback: 'Failed to remove menu item'),
            ),
          ),
        );
      }
    }
  }

  String? _categoryName(String? categoryId) {
    if (categoryId == null) return null;
    for (final category in _categories) {
      if (category.id == categoryId) return category.name;
    }
    return null;
  }

  void _openBulkImport() {
    MenuBulkImportSheet.show(context, onImported: _loadMenu);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Menu Management'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file_outlined),
            tooltip: 'Import Excel',
            onPressed: _openBulkImport,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMenu,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddItem,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, __) => const AppCard(
          child: Row(
            children: [
              SkeletonLoader(height: 56, width: 56),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoader(height: 16, width: 140),
                    SizedBox(height: 6),
                    SkeletonLoader(height: 12, width: 80),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return EmptyState(
        icon: Icons.restaurant_menu,
        title: _error!,
        action: ElevatedButton(
          onPressed: _loadMenu,
          child: const Text('Retry'),
        ),
      );
    }

    final items = _items ?? [];

    return RefreshIndicator(
      onRefresh: _loadMenu,
      color: AppColors.secondary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          88,
        ),
        children: [
          _CategoriesSection(
            categories: _categories,
            onAdd: _openAddCategory,
            onEdit: _openEditCategory,
            onDelete: _deleteCategory,
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _openBulkImport,
            icon: const Icon(Icons.table_view_rounded),
            label: const Text('Bulk import from Excel'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(
                'Menu Items',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              Text(
                '${items.length} items',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: EmptyState(
                icon: Icons.menu_book_outlined,
                title: 'No menu items',
                subtitle: 'Add your first menu item to get started',
              ),
            )
          else
            ...items.map((item) {
              final categoryName = _categoryName(item.categoryId);
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: AppCard(
                  child: Row(
                    children: [
                      FoodImage(
                        imageUrl: item.image,
                        itemName: item.name,
                        width: 64,
                        height: 64,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.name,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                ),
                                if (!item.isAvailable)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.error
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.full,
                                      ),
                                    ),
                                    child: const Text(
                                      'Hidden',
                                      style: TextStyle(
                                        color: AppColors.error,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                if (item.isVegetarian)
                                  const Icon(
                                    Icons.eco,
                                    size: 16,
                                    color: AppColors.success,
                                  ),
                                if (item.isFeatured) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.star,
                                    size: 16,
                                    color: AppColors.warning,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formatCurrency(item.price),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: AppColors.secondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            if (categoryName != null)
                              Text(
                                categoryName,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            if (item.variants.isNotEmpty)
                              Text(
                                '${item.variants.length} variants',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openEditItem(item),
                        tooltip: 'Edit',
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                        onPressed: () => _deleteItem(item),
                        tooltip: 'Remove',
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({
    required this.categories,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<CategoryModel> categories;
  final VoidCallback onAdd;
  final void Function(CategoryModel category) onEdit;
  final void Function(CategoryModel category) onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'Categories',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (categories.isEmpty)
          AppCard(
            child: Column(
              children: [
                const Icon(
                  Icons.category_outlined,
                  color: AppColors.textMuted,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  'No categories yet',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Category'),
                ),
              ],
            ),
          )
        else
          ...categories.map(
            (category) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.category_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (category.description != null &&
                              category.description!.isNotEmpty)
                            Text(
                              category.description!,
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            '${category.itemCount} item(s)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => onEdit(category),
                      tooltip: 'Edit',
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        color: AppColors.error,
                      ),
                      onPressed: () => onDelete(category),
                      tooltip: 'Remove',
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
