import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'core/config/company_app_config.dart';
import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/responsive_layout.dart';
import 'core/cubits/app_cubits.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';

class OrderPlaceApp extends StatefulWidget {
  const OrderPlaceApp({super.key});

  @override
  State<OrderPlaceApp> createState() => _OrderPlaceAppState();
}

class _OrderPlaceAppState extends State<OrderPlaceApp> {
  late final AuthBloc _authBloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = getIt<AuthBloc>();
    _router = createRouter(_authBloc);
    appRouter = _router;
  }

  @override
  void dispose() {
    _authBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(
          value: _authBloc,
        ),
        BlocProvider<CartCubit>(
          create: (_) => getIt<CartCubit>(),
        ),
        BlocProvider<SessionCubit>(
          create: (_) => getIt<SessionCubit>(),
        ),
      ],
      child: MaterialApp.router(
        title: CompanyAppConfig.displayName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          final width = MediaQuery.sizeOf(context).width;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                scale.clamp(0.9, width > Responsive.tablet ? 1.05 : 1.0),
              ),
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
        routerConfig: _router,
      ),
    );
  }
}
