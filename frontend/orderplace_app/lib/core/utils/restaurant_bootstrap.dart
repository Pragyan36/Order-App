import '../config/company_app_config.dart';
import '../cubits/app_cubits.dart';
import '../di/injection.dart';
import '../models/models.dart';
import '../repositories/repositories.dart';
import '../../features/auth/data/repositories/auth_repository.dart';

Future<RestaurantModel?> ensureDefaultRestaurant(
  SessionCubit session, {
  String? restaurantId,
}) async {
  final current = session.state.restaurant;
  if (current != null) {
    if (restaurantId == null || current.id == restaurantId) {
      return current;
    }
  }

  final restaurant = await getIt<RestaurantRepository>().getDefaultRestaurant(
    restaurantId: restaurantId,
  );
  if (restaurant != null) {
    session.setRestaurant(restaurant);
  }
  return restaurant;
}

Future<void> bootstrapRestaurantForUser(
  SessionCubit session, {
  UserModel? user,
}) async {
  final resolvedUser = user ?? await getIt<AuthRepository>().getStoredUser();
  final restaurantId = resolvedUser?.restaurantId;
  if (restaurantId == null || restaurantId.isEmpty) {
    return;
  }

  session.clear();
  await ensureDefaultRestaurant(session, restaurantId: restaurantId);
}
