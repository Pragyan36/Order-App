import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/models.dart';

class CartCubit extends Cubit<List<CartItem>> {
  CartCubit() : super(const []);

  void addItem(MenuItemModel item, {MenuVariantModel? variant, String? notes}) {
    final existingIndex = state.indexWhere(
      (c) =>
          c.menuItem.id == item.id &&
          c.variant?.id == variant?.id &&
          c.notes == notes,
    );

    if (existingIndex >= 0) {
      final updated = List<CartItem>.from(state);
      updated[existingIndex] = updated[existingIndex].copyWith(
        quantity: updated[existingIndex].quantity + 1,
      );
      emit(updated);
    } else {
      emit([
        ...state,
        CartItem(menuItem: item, quantity: 1, variant: variant, notes: notes),
      ]);
    }
  }

  void removeItem(CartItem item) {
    emit(state.where((c) => c != item).toList());
  }

  void updateQuantity(CartItem item, int quantity) {
    if (quantity <= 0) {
      removeItem(item);
      return;
    }
    emit(state
        .map((c) => c == item ? c.copyWith(quantity: quantity) : c)
        .toList());
  }

  void clear() => emit(const []);

  double get subtotal =>
      state.fold(0, (sum, item) => sum + item.totalPrice);

  int get itemCount =>
      state.fold(0, (sum, item) => sum + item.quantity);
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit() : super(const SessionState());

  void setRestaurant(RestaurantModel restaurant) {
    emit(state.copyWith(restaurant: restaurant));
  }

  void setTable(TableModel table, {TablePartyModel? party, String? currentUserId}) {
    final switchedTable =
        state.table?.id != null && state.table!.id != table.id;
    final switchedParty =
        party != null && state.tableParty?.id != party.id;
    var activeOrderId =
        switchedTable || switchedParty ? null : state.activeOrderId;

    final order = party?.currentOrder ?? table.effectiveOrder;
    if (canCustomerModifyOpenOrder(order, currentUserId)) {
      activeOrderId = order!.id;
    } else if (order != null || switchedTable || switchedParty) {
      activeOrderId = null;
    }

    emit(SessionState(
      restaurant: state.restaurant,
      table: table,
      tableParty: party ?? table.selectedParty,
      activeOrderId: activeOrderId,
    ));
  }

  void setTableParty(TablePartyModel party, {String? currentUserId}) {
    if (state.table == null) return;
    setTable(state.table!, party: party, currentUserId: currentUserId);
  }

  void setActiveOrder(OrderModel order, {String? currentUserId}) {
    if (!isOrderOpen(order.status)) {
      emit(state.copyWith(clearActiveOrder: true));
      return;
    }
    if (!canCustomerModifyOrder(order, currentUserId)) {
      emit(state.copyWith(clearActiveOrder: true));
      return;
    }
    emit(state.copyWith(activeOrderId: order.id));
  }

  void clear() => emit(const SessionState());
}

class SessionState extends Equatable {
  const SessionState({
    this.restaurant,
    this.table,
    this.tableParty,
    this.activeOrderId,
  });

  final RestaurantModel? restaurant;
  final TableModel? table;
  final TablePartyModel? tableParty;
  final String? activeOrderId;

  bool get hasOpenOrder => activeOrderId != null;

  SessionState copyWith({
    RestaurantModel? restaurant,
    TableModel? table,
    TablePartyModel? tableParty,
    String? activeOrderId,
    bool clearActiveOrder = false,
    bool clearTableParty = false,
  }) =>
      SessionState(
        restaurant: restaurant ?? this.restaurant,
        table: table ?? this.table,
        tableParty:
            clearTableParty ? null : (tableParty ?? this.tableParty),
        activeOrderId:
            clearActiveOrder ? null : (activeOrderId ?? this.activeOrderId),
      );

  @override
  List<Object?> get props => [restaurant, table, tableParty, activeOrderId];
}
