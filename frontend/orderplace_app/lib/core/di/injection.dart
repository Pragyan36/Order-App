import 'package:get_it/get_it.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/socket_service.dart';
import '../repositories/repositories.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/orders/presentation/bloc/order_bloc.dart';
import '../cubits/app_cubits.dart';

final getIt = GetIt.instance;

Future<void> setupDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(prefs);

  const storage = FlutterSecureStorage();
  getIt.registerSingleton<FlutterSecureStorage>(storage);

  getIt.registerLazySingleton<ApiClient>(() => ApiClient(storage));
  getIt.registerLazySingleton<SocketService>(() => SocketService(storage));

  getIt.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSource(storage, prefs),
  );
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepository(getIt(), getIt()),
  );

  getIt.registerLazySingleton<OrderRepository>(
    () => OrderRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<RestaurantRepository>(
    () => RestaurantRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<MenuRepository>(
    () => MenuRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<TableRepository>(
    () => TableRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<StaffRepository>(
    () => StaffRepository(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<PlatformRepository>(
    () => PlatformRepository(getIt<ApiClient>()),
  );

  getIt.registerFactory<AuthBloc>(() => AuthBloc(getIt()));
  getIt.registerFactory<OrderBloc>(() => OrderBloc(getIt()));
  getIt.registerLazySingleton<CartCubit>(() => CartCubit());
  getIt.registerLazySingleton<SessionCubit>(() => SessionCubit());
}
