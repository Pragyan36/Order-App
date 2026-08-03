part of 'auth_bloc.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthOnboarding extends AuthState {
  const AuthOnboarding();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.role, this.user});

  final String role;
  final UserModel? user;

  @override
  List<Object?> get props => [role, user];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

extension AuthStateX on AuthState {
  String? get currentUserId {
    final state = this;
    if (state is AuthAuthenticated) return state.user?.id;
    return null;
  }
}
