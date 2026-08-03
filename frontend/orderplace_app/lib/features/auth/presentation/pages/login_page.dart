import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/ui_components.dart';
import '../../../../core/widgets/responsive_layout.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'order@orderplace.com');
  final _passwordController = TextEditingController(text: '123');
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2E26),
      resizeToAvoidBottomInset: true,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            switch (state.role.toUpperCase()) {
              case 'SUPER_ADMIN':
                context.go(AppRoutes.tricoreDashboard);
              case 'ADMIN':
                context.go(AppRoutes.adminDashboard);
              case 'STAFF':
                context.go(AppRoutes.home);
              case 'KITCHEN':
                context.go(AppRoutes.kitchen);
              default:
                context.go(AppRoutes.home);
            }
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          final errorMessage = state is AuthError ? state.message : null;

          if (context.isDesktop) {
            return Row(
              children: [
                Expanded(flex: 11, child: _LoginShowcasePanel()),
                Expanded(
                  flex: 9,
                  child: _LoginFormPanel(
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    formKey: _formKey,
                    emailController: _emailController,
                    passwordController: _passwordController,
                    obscurePassword: _obscurePassword,
                    onTogglePassword: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    onSubmit: _submit,
                    compact: false,
                  ),
                ),
              ],
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              return Container(
                width: double.infinity,
                height: constraints.maxHeight,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0F2E26),
                      Color(0xFF1A3B32),
                      Color(0xFF2D6A4F),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    const Positioned.fill(child: _LoginDoodleBackground()),
                    Positioned(
                      top: -80,
                      right: -40,
                      child: _GlowOrb(
                        size: 220,
                        color: AppColors.heroAmber.withValues(alpha: 0.35),
                      ),
                    ),
                    Positioned(
                      bottom: -40,
                      left: -60,
                      child: _GlowOrb(
                        size: 200,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    SafeArea(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight -
                                MediaQuery.paddingOf(context).vertical -
                                40,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const _LoginBrandMark(compact: true),
                              const SizedBox(height: 28),
                              _LoginFormPanel(
                                isLoading: isLoading,
                                errorMessage: errorMessage,
                                formKey: _formKey,
                                emailController: _emailController,
                                passwordController: _passwordController,
                                obscurePassword: _obscurePassword,
                                onTogglePassword: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                onSubmit: _submit,
                                compact: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    context.read<AuthBloc>().add(AuthLoginRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ));
  }
}

class _LoginDoodleBackground extends StatelessWidget {
  const _LoginDoodleBackground();

  static const _doodles = [
    _DoodleItem(Icons.local_pizza_outlined, 0.10, 0.14, 34, -0.2),
    _DoodleItem(Icons.ramen_dining_outlined, 0.78, 0.10, 30, 0.15),
    _DoodleItem(Icons.local_cafe_outlined, 0.88, 0.28, 26, -0.35),
    _DoodleItem(Icons.restaurant_outlined, 0.12, 0.36, 32, 0.1),
    _DoodleItem(Icons.eco_outlined, 0.72, 0.40, 28, 0.25),
    _DoodleItem(Icons.set_meal_outlined, 0.06, 0.58, 30, -0.15),
    _DoodleItem(Icons.icecream_outlined, 0.82, 0.62, 34, 0.3),
    _DoodleItem(Icons.bakery_dining_outlined, 0.38, 0.76, 28, -0.1),
    _DoodleItem(Icons.lunch_dining_outlined, 0.58, 0.18, 26, 0.2),
    _DoodleItem(Icons.emoji_food_beverage_outlined, 0.22, 0.72, 24, 0.4),
    _DoodleItem(Icons.rice_bowl_outlined, 0.48, 0.48, 30, -0.25),
    _DoodleItem(Icons.local_bar_outlined, 0.92, 0.50, 22, 0.12),
    _DoodleItem(Icons.soup_kitchen_outlined, 0.28, 0.08, 22, 0.35),
    _DoodleItem(Icons.egg_alt_outlined, 0.65, 0.28, 24, -0.18),
    _DoodleItem(Icons.cookie_outlined, 0.42, 0.22, 20, 0.45),
    _DoodleItem(Icons.flatware, 0.18, 0.52, 26, -0.3),
    _DoodleItem(Icons.table_restaurant_outlined, 0.52, 0.64, 28, 0.08),
    _DoodleItem(Icons.kebab_dining, 0.74, 0.82, 24, -0.22),
    _DoodleItem(Icons.takeout_dining_outlined, 0.04, 0.34, 22, 0.28),
    _DoodleItem(Icons.wine_bar_outlined, 0.34, 0.42, 20, -0.12),
    _DoodleItem(Icons.coffee_maker_outlined, 0.62, 0.52, 22, 0.32),
    _DoodleItem(Icons.outdoor_grill_outlined, 0.46, 0.08, 26, -0.4),
    _DoodleItem(Icons.blender_outlined, 0.96, 0.72, 20, 0.15),
    _DoodleItem(Icons.qr_code_scanner_rounded, 0.24, 0.28, 22, 0.1),
    _DoodleItem(Icons.table_bar_rounded, 0.86, 0.42, 24, -0.28),
    _DoodleItem(Icons.shopping_bag_outlined, 0.08, 0.86, 22, 0.2),
    _DoodleItem(Icons.receipt_long_outlined, 0.68, 0.14, 20, -0.15),
    _DoodleItem(Icons.grass_outlined, 0.54, 0.34, 18, 0.5),
    _DoodleItem(Icons.spa_outlined, 0.32, 0.58, 18, -0.35),
    _DoodleItem(Icons.local_dining_outlined, 0.76, 0.56, 20, 0.22),
    // Smaller accent doodles
    _DoodleItem(Icons.local_pizza_outlined, 0.50, 0.12, 16, 0.6, 0.05),
    _DoodleItem(Icons.local_cafe_outlined, 0.20, 0.44, 14, -0.5, 0.05),
    _DoodleItem(Icons.eco_outlined, 0.90, 0.16, 14, 0.3, 0.05),
    _DoodleItem(Icons.icecream_outlined, 0.14, 0.68, 16, -0.2, 0.05),
    _DoodleItem(Icons.ramen_dining_outlined, 0.44, 0.88, 15, 0.4, 0.05),
    _DoodleItem(Icons.cookie_outlined, 0.58, 0.42, 14, -0.45, 0.05),
    _DoodleItem(Icons.set_meal_outlined, 0.36, 0.30, 15, 0.25, 0.05),
    _DoodleItem(Icons.restaurant_outlined, 0.82, 0.88, 16, -0.1, 0.05),
    _DoodleItem(Icons.rice_bowl_outlined, 0.02, 0.48, 14, 0.55, 0.05),
    _DoodleItem(Icons.emoji_food_beverage_outlined, 0.66, 0.68, 14, -0.35, 0.05),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: const _DoodleSketchPainter(),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            if (!w.isFinite || !h.isFinite || w <= 0 || h <= 0) {
              return const SizedBox.shrink();
            }

            return Stack(
              clipBehavior: Clip.none,
              children: _doodles.map((doodle) {
                return Positioned(
                  left: w * doodle.x - doodle.size / 2,
                  top: h * doodle.y - doodle.size / 2,
                  child: Transform.rotate(
                    angle: doodle.rotation,
                    child: Icon(
                      doodle.icon,
                      size: doodle.size,
                      color: Colors.white.withValues(alpha: doodle.opacity),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }
}

class _DoodleItem {
  const _DoodleItem(
    this.icon,
    this.x,
    this.y,
    this.size,
    this.rotation, [
    this.opacity = 0.09,
  ]);

  final IconData icon;
  final double x;
  final double y;
  final double size;
  final double rotation;
  final double opacity;
}

class _DoodleSketchPainter extends CustomPainter {
  const _DoodleSketchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final lightStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;

    void circle(Offset c, double r, [Paint? paint]) {
      canvas.drawCircle(c, r, paint ?? stroke);
    }

    void arc(Offset c, double r, double start, double sweep, [Paint? paint]) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        start,
        sweep,
        false,
        paint ?? stroke,
      );
    }

    void squiggle(double x1, double y1, double x2, double y2, double cx, double cy) {
      final path = Path()
        ..moveTo(size.width * x1, size.height * y1)
        ..quadraticBezierTo(
          size.width * cx,
          size.height * cy,
          size.width * x2,
          size.height * y2,
        );
      canvas.drawPath(path, lightStroke);
    }

    void star(Offset c, double r) {
      canvas.drawLine(
        Offset(c.dx - r, c.dy),
        Offset(c.dx + r, c.dy),
        lightStroke,
      );
      canvas.drawLine(
        Offset(c.dx, c.dy - r),
        Offset(c.dx, c.dy + r),
        lightStroke,
      );
    }

    // Circles & arcs
    circle(Offset(size.width * 0.18, size.height * 0.22), 18);
    circle(Offset(size.width * 0.84, size.height * 0.18), 14);
    circle(Offset(size.width * 0.45, size.height * 0.38), 10, lightStroke);
    circle(Offset(size.width * 0.68, size.height * 0.24), 8, lightStroke);
    circle(Offset(size.width * 0.08, size.height * 0.74), 12, lightStroke);
    circle(Offset(size.width * 0.92, size.height * 0.38), 11);
    arc(Offset(size.width * 0.30, size.height * 0.55), 22, 0.2, 2.4);
    arc(Offset(size.width * 0.70, size.height * 0.70), 16, -0.5, 1.8);
    arc(Offset(size.width * 0.52, size.height * 0.16), 12, 0.8, 1.6, lightStroke);
    arc(Offset(size.width * 0.15, size.height * 0.42), 14, -1.2, 2.0, lightStroke);
    arc(Offset(size.width * 0.88, size.height * 0.58), 10, 0.4, 2.2, lightStroke);

    // Wavy paths
    squiggle(0.05, 0.82, 0.55, 0.80, 0.30, 0.88);
    squiggle(0.62, 0.30, 0.80, 0.34, 0.72, 0.26);
    squiggle(0.25, 0.18, 0.42, 0.26, 0.34, 0.12);
    squiggle(0.70, 0.46, 0.90, 0.44, 0.82, 0.52);
    squiggle(0.10, 0.62, 0.28, 0.68, 0.18, 0.72);
    squiggle(0.48, 0.72, 0.72, 0.78, 0.60, 0.66);
    squiggle(0.35, 0.52, 0.50, 0.58, 0.44, 0.48);

    // Stars / sparkles
    star(Offset(size.width * 0.26, size.height * 0.16), 4);
    star(Offset(size.width * 0.56, size.height * 0.44), 3);
    star(Offset(size.width * 0.78, size.height * 0.32), 3.5);
    star(Offset(size.width * 0.40, size.height * 0.68), 4);
    star(Offset(size.width * 0.94, size.height * 0.82), 3);
    star(Offset(size.width * 0.06, size.height * 0.26), 3);

    // Dotted rings
    for (var i = 0; i < 8; i++) {
      final angle = i * 0.785;
      final cx = size.width * 0.60 + 20 * (i.isEven ? 1 : 0.7) * (i % 3 == 0 ? 1.2 : 1);
      final cy = size.height * 0.86;
      canvas.drawCircle(
        Offset(cx + 9 * (i / 8), cy + 4 * (i % 2)),
        1.2,
        Paint()..color = Colors.white.withValues(alpha: 0.07),
      );
      arc(
        Offset(size.width * 0.58, size.height * 0.84),
        14 + i * 0.5,
        angle,
        0.35,
        lightStroke,
      );
    }

    // Plate ovals
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.33, size.height * 0.90),
        width: 36,
        height: 14,
      ),
      lightStroke,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.74, size.height * 0.06),
        width: 28,
        height: 10,
      ),
      lightStroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, Colors.transparent]),
      ),
    );
  }
}

class _LoginShowcasePanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F2E26),
            Color(0xFF1A3B32),
            Color(0xFF2D6A4F),
          ],
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: _LoginDoodleBackground()),
          Positioned(
            top: -100,
            right: -80,
            child: _GlowOrb(
              size: 320,
              color: AppColors.heroAmber.withValues(alpha: 0.28),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -40,
            child: _GlowOrb(
              size: 240,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _LoginBrandMark(),
                const Spacer(),
                Text(
                  'Serve faster.\nOrder smarter.',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        height: 1.08,
                        letterSpacing: -1.2,
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  'QR table ordering, live kitchen flow, split tables, and payments — all in one place.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.62),
                    fontSize: 16,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: const [
                    _FeatureChip(
                      icon: Icons.qr_code_scanner_rounded,
                      label: 'Scan & order',
                    ),
                    _FeatureChip(
                      icon: Icons.table_bar_rounded,
                      label: 'Split tables',
                    ),
                    _FeatureChip(
                      icon: Icons.monitor_heart_outlined,
                      label: 'Live tracking',
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Row(
                  children: [
                    _StatBubble(value: '3×', label: 'Faster seating'),
                    const SizedBox(width: 16),
                    _StatBubble(value: 'Live', label: 'Kitchen sync'),
                  ],
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginBrandMark extends StatelessWidget {
  const _LoginBrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 44 : 52,
          height: compact ? 44 : 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppColors.accentGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.heroAmber.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            Icons.restaurant_menu_rounded,
            color: AppColors.primary,
            size: compact ? 24 : 28,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OrderPlace',
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 18 : 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Restaurant ordering suite',
              style: TextStyle(
                color: Colors.white.withValues(alpha: compact ? 0.65 : 0.55),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.full),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.heroAmber, size: 18),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBubble extends StatelessWidget {
  const _StatBubble({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.heroAmber,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginFormPanel extends StatelessWidget {
  const _LoginFormPanel({
    required this.isLoading,
    required this.errorMessage,
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.onTogglePassword,
    required this.onSubmit,
    required this.compact,
  });

  final bool isLoading;
  final String? errorMessage;
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final formCard = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.elevated,
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      padding: const EdgeInsets.all(28),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (compact) ...[
              Text(
                'Sign in',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Access your menu, tables, and orders',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
              ),
              const SizedBox(height: 24),
            ],
            if (errorMessage != null) ...[
              ErrorMessageBanner(message: errorMessage!),
              const SizedBox(height: 16),
            ],
            AppTextField(
              controller: emailController,
              label: 'Email address',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  v?.contains('@') == true ? null : 'Enter a valid email',
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: passwordController,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              obscureText: obscurePassword,
              validator: (v) =>
                  (v?.length ?? 0) >= 3 ? null : 'Minimum 3 characters',
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onTogglePassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                child: Text(
                  obscurePassword ? 'Show password' : 'Hide password',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            PrimaryButton(
              label: 'Sign In',
              isLoading: isLoading,
              onPressed: onSubmit,
            ),
          ],
        ),
      ),
    );

    if (compact) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: formCard,
      );
    }

    return Container(
      color: AppColors.background,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(40),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Welcome back',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: AppColors.textPrimary,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sign in to your restaurant workspace',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 28),
                formCard,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
