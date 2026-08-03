import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/repositories/repositories.dart';

class OrderBloc extends Bloc<OrderEvent, OrderState> {
  OrderBloc(this._repository) : super(const OrderInitial()) {
    on<OrdersLoadRequested>(_onLoad);
    on<OrderPlaceRequested>(_onPlace);
    on<OrderAddItemsRequested>(_onAddItems);
    on<OrderStatusUpdateRequested>(_onStatusUpdate);
    on<OrderPaymentRequested>(_onPayment);
  }

  final OrderRepository _repository;

  Future<void> _onLoad(
    OrdersLoadRequested event,
    Emitter<OrderState> emit,
  ) async {
    emit(const OrdersLoading());
    try {
      final orders = switch (event.type) {
        OrderLoadType.live => await _repository.getLiveOrders(),
        OrderLoadType.kitchen => await _repository.getKitchenOrders(),
        OrderLoadType.my => await _repository.getMyOrders(),
      };
      emit(OrdersLoaded(orders));
    } catch (e) {
      emit(OrdersError(apiErrorMessage(e, fallback: 'Failed to load orders')));
    }
  }

  Future<void> _onPlace(
    OrderPlaceRequested event,
    Emitter<OrderState> emit,
  ) async {
    emit(const OrderPlacing());
    try {
      final order = await _repository.placeOrder(
        tableId: event.tableId,
        restaurantId: event.restaurantId,
        branchId: event.branchId,
        tablePartyId: event.tablePartyId,
        notes: event.notes,
        items: event.items,
      );
      emit(OrderPlaced(order));
    } catch (e) {
      emit(OrdersError(apiErrorMessage(e, fallback: 'Failed to place order')));
    }
  }

  Future<void> _onAddItems(
    OrderAddItemsRequested event,
    Emitter<OrderState> emit,
  ) async {
    emit(const OrderPlacing());
    try {
      final order = await _repository.addItemsToOrder(
        orderId: event.orderId,
        notes: event.notes,
        items: event.items,
      );
      emit(OrderPlaced(order));
    } catch (e) {
      emit(OrdersError(
        apiErrorMessage(e, fallback: 'Failed to add items to order'),
      ));
    }
  }

  Future<void> _onStatusUpdate(
    OrderStatusUpdateRequested event,
    Emitter<OrderState> emit,
  ) async {
    try {
      final order =
          await _repository.updateOrderStatus(event.orderId, event.status);
      emit(OrderUpdated(order));
    } catch (e) {
      emit(OrdersError(
        apiErrorMessage(e, fallback: 'Failed to update order status'),
      ));
    }
  }

  Future<void> _onPayment(
    OrderPaymentRequested event,
    Emitter<OrderState> emit,
  ) async {
    try {
      await _repository.processPayment(
        orderId: event.orderId,
        method: event.method,
        reference: event.reference,
      );
      emit(const OrderPaymentSuccess());
    } catch (e) {
      emit(OrdersError(apiErrorMessage(e, fallback: 'Payment failed')));
    }
  }
}

enum OrderLoadType { live, kitchen, my }

sealed class OrderEvent extends Equatable {
  const OrderEvent();
  @override
  List<Object?> get props => [];
}

class OrdersLoadRequested extends OrderEvent {
  const OrdersLoadRequested(this.type);
  final OrderLoadType type;
  @override
  List<Object?> get props => [type];
}

class OrderPlaceRequested extends OrderEvent {
  const OrderPlaceRequested({
    required this.tableId,
    required this.restaurantId,
    this.branchId,
    this.tablePartyId,
    this.notes,
    required this.items,
  });
  final String tableId;
  final String restaurantId;
  final String? branchId;
  final String? tablePartyId;
  final String? notes;
  final List<Map<String, dynamic>> items;
  @override
  List<Object?> get props => [tableId, restaurantId, tablePartyId, items];
}

class OrderAddItemsRequested extends OrderEvent {
  const OrderAddItemsRequested({
    required this.orderId,
    this.notes,
    required this.items,
  });
  final String orderId;
  final String? notes;
  final List<Map<String, dynamic>> items;
  @override
  List<Object?> get props => [orderId, items];
}

class OrderStatusUpdateRequested extends OrderEvent {
  const OrderStatusUpdateRequested({
    required this.orderId,
    required this.status,
  });
  final String orderId;
  final String status;
  @override
  List<Object?> get props => [orderId, status];
}

class OrderPaymentRequested extends OrderEvent {
  const OrderPaymentRequested({
    required this.orderId,
    required this.method,
    this.reference,
  });
  final String orderId;
  final String method;
  final String? reference;
  @override
  List<Object?> get props => [orderId, method];
}

sealed class OrderState extends Equatable {
  const OrderState();
  @override
  List<Object?> get props => [];
}

class OrderInitial extends OrderState {
  const OrderInitial();
}

class OrdersLoading extends OrderState {
  const OrdersLoading();
}

class OrderPlacing extends OrderState {
  const OrderPlacing();
}

class OrdersLoaded extends OrderState {
  const OrdersLoaded(this.orders);
  final List<OrderModel> orders;
  @override
  List<Object?> get props => [orders];
}

class OrderPlaced extends OrderState {
  const OrderPlaced(this.order);
  final OrderModel order;
  @override
  List<Object?> get props => [order];
}

class OrderUpdated extends OrderState {
  const OrderUpdated(this.order);
  final OrderModel order;
  @override
  List<Object?> get props => [order];
}

class OrderPaymentSuccess extends OrderState {
  const OrderPaymentSuccess();
}

class OrdersError extends OrderState {
  const OrdersError(this.message);
  final String message;
  @override
  List<Object?> get props => [message];
}
