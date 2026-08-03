part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.email,
    required this.password,
    required this.firstName,
    this.lastName,
  });

  final String email;
  final String password;
  final String firstName;
  final String? lastName;

  @override
  List<Object?> get props => [email, password, firstName, lastName];
}

class AuthGuestLoginRequested extends AuthEvent {
  const AuthGuestLoginRequested({required this.firstName});

  final String firstName;

  @override
  List<Object?> get props => [firstName];
}

class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

class AuthOnboardingCompleted extends AuthEvent {
  const AuthOnboardingCompleted();
}
