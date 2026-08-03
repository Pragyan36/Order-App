import 'package:socket_io_client/socket_io_client.dart' as io;
import '../constants/api_constants.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SocketService {
  SocketService(this._storage);

  final FlutterSecureStorage _storage;
  io.Socket? _socket;

  io.Socket? get socket => _socket;

  Future<void> connect() async {
    if (_socket?.connected == true) return;

    final token = await _storage.read(key: StorageKeys.accessToken);

    _socket = io.io(
      ApiConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .setAuth({'token': token})
          .build(),
    );

    _socket!.connect();
  }

  void joinRestaurant(String restaurantId) {
    _socket?.emit('joinRestaurant', {'restaurantId': restaurantId});
  }

  void joinTable(String tableId) {
    _socket?.emit('joinTable', {'tableId': tableId});
  }

  void onOrderUpdated(void Function(dynamic) callback) {
    _socket?.on('orderUpdated', callback);
  }

  void onTableUpdated(void Function(dynamic) callback) {
    _socket?.on('tableUpdated', callback);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}
