import 'package:flutter_bloc/flutter_bloc.dart';
import 'auth_event.dart';
import 'auth_state.dart';
import '../repositories/auth_repository.dart';
import '../../../core/models/models.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(AuthState.initial()) {
    on<CheckAuthStatus>(_onCheckAuthStatus);
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<TokenExpired>(_onTokenExpired);
    on<UpdateUser>(_onUpdateUser);
  }

  Future<void> _onUpdateUser(
    UpdateUser event,
    Emitter<AuthState> emit,
  ) async {
    if (state.isAuthenticated) {
      emit(state.copyWith(user: event.user, status: AuthStatus.authenticated));
    }
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatus event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthState.loading());

    try {
      final user = await _authRepository.tryAutoLogin();

      if (user != null) {
        emit(AuthState.authenticated(user: user));
      } else {
        emit(AuthState.unauthenticated());
      }
    } catch (e) {
      emit(AuthState.unauthenticated());
    }
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthState.loading());

    try {
      final result = await _authRepository.login(
        email: event.email,
        password: event.password,
      );

      if (result is ApiSuccess<AuthResponse>) {
        emit(AuthState.authenticated(user: result.data.user));
      } else if (result is ApiFailure<AuthResponse>) {
        emit(AuthState.error('Email ou mot de passe incorrect.'));
      }
    } catch (e) {
      emit(AuthState.error('Une erreur inattendue est survenue'));
    }
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(AuthState.unauthenticated());
  }

  Future<void> _onTokenExpired(
    TokenExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(AuthState.error('Votre session a expiré. Veuillez vous reconnecter.'));
  }
}
