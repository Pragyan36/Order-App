import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/models/models.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/cubits/app_cubits.dart';
import '../../../../core/services/device_heartbeat_service.dart';
import '../../../../core/utils/restaurant_bootstrap.dart';
import '../../data/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._repository) : super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheckRequested);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthGuestLoginRequested>(_onGuestLoginRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthOnboardingCompleted>(_onOnboardingCompleted);
  }

  final AuthRepository _repository;

  Future<void> _onCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final token = await _repository.getAccessToken();
      if (token == null) {
        final onboardingDone = await _repository.isOnboardingComplete();
        emit(onboardingDone ? const AuthUnauthenticated() : const AuthOnboarding());
        return;
      }
      final role = await _repository.getUserRole();
      final user = await _repository.getStoredUser();
      final resolvedRole =
          role ?? (user != null ? roleToApiString(user.role) : 'CUSTOMER');
      emit(AuthAuthenticated(
        role: resolvedRole,
        user: user,
      ));
      await bootstrapRestaurantForUser(getIt<SessionCubit>(), user: user);
      await sendDeviceHeartbeatForRole(resolvedRole);
    } catch (e) {
      emit(AuthError(apiErrorMessage(e, fallback: 'Something went wrong')));
    }
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.login(
        email: event.email,
        password: event.password,
      );
      final role = roleToApiString(user.role);
      emit(AuthAuthenticated(role: role, user: user));
      await bootstrapRestaurantForUser(getIt<SessionCubit>(), user: user);
      await sendDeviceHeartbeatForRole(role);
    } catch (e) {
      emit(AuthError(
        apiErrorMessage(
          e,
          fallback: 'Incorrect email or password. Please try again.',
        ),
      ));
    }
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.register(
        email: event.email,
        password: event.password,
        firstName: event.firstName,
        lastName: event.lastName,
      );
      emit(AuthAuthenticated(
        role: roleToApiString(user.role),
        user: user,
      ));
    } catch (e) {
      emit(AuthError(
        apiErrorMessage(e, fallback: 'Registration failed. Please try again.'),
      ));
    }
  }

  Future<void> _onGuestLoginRequested(
    AuthGuestLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      final user = await _repository.guestLogin(firstName: event.firstName);
      emit(AuthAuthenticated(
        role: roleToApiString(user.role),
        user: user,
      ));
    } catch (e) {
      emit(AuthError(apiErrorMessage(e, fallback: 'Guest login failed.')));
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.logout();
    getIt<SessionCubit>().clear();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onOnboardingCompleted(
    AuthOnboardingCompleted event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.completeOnboarding();
    emit(const AuthUnauthenticated());
  }
}
