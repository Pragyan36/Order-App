import 'package:flutter/material.dart';

import '../constants/app_colors.dart';



/// Branded primary action button with gradient and shadow.

class PrimaryButton extends StatelessWidget {

  const PrimaryButton({

    super.key,

    required this.label,

    required this.onPressed,

    this.isLoading = false,

    this.icon,

    this.expand = true,

  });



  final String label;

  final VoidCallback? onPressed;

  final bool isLoading;

  final IconData? icon;

  final bool expand;



  @override

  Widget build(BuildContext context) {

    final child = isLoading

        ? const SizedBox(

            height: 22,

            width: 22,

            child: CircularProgressIndicator(

              strokeWidth: 2.5,

              color: Colors.white,

            ),

          )

        : Row(

            mainAxisSize: MainAxisSize.min,

            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              if (icon != null) ...[

                Icon(icon, size: 20),

                const SizedBox(width: 8),

              ],

              Text(label),

            ],

          );



    final button = DecoratedBox(

      decoration: BoxDecoration(

        gradient: onPressed == null || isLoading

            ? null

            : const LinearGradient(

                colors: AppColors.primaryGradient,

                begin: Alignment.topLeft,

                end: Alignment.bottomRight,

              ),

        borderRadius: BorderRadius.circular(AppRadius.md),

        boxShadow: onPressed == null || isLoading

            ? null

            : AppShadows.soft,

        color: onPressed == null || isLoading

            ? AppColors.textMuted

            : null,

      ),

      child: Material(

        color: Colors.transparent,

        child: InkWell(

          onTap: isLoading ? null : onPressed,

          borderRadius: BorderRadius.circular(AppRadius.md),

          child: Container(

            constraints: const BoxConstraints(minHeight: 54),

            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),

            alignment: Alignment.center,

            child: DefaultTextStyle(

              style: const TextStyle(

                color: Colors.white,

                fontWeight: FontWeight.w700,

                fontSize: 15,

              ),

              child: child,

            ),

          ),

        ),

      ),

    );



    return expand ? SizedBox(width: double.infinity, child: button) : button;

  }

}



/// Secondary outlined action.

class SecondaryButton extends StatelessWidget {

  const SecondaryButton({

    super.key,

    required this.label,

    required this.onPressed,

    this.icon,

  });



  final String label;

  final VoidCallback? onPressed;

  final IconData? icon;



  @override

  Widget build(BuildContext context) {

    return SizedBox(

      width: double.infinity,

      height: 54,

      child: OutlinedButton(

        onPressed: onPressed,

        style: OutlinedButton.styleFrom(

          backgroundColor: AppColors.surface,

        ),

        child: Row(

          mainAxisAlignment: MainAxisAlignment.center,

          children: [

            if (icon != null) ...[

              Icon(icon, size: 20),

              const SizedBox(width: 8),

            ],

            Text(label),

          ],

        ),

      ),

    );

  }

}



/// Uppercase muted section label (dashboard style).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1,
      ),
    );
  }
}

/// Section title with optional orange link action (e.g. Recent orders).
class PageLinkHeader extends StatelessWidget {
  const PageLinkHeader({
    super.key,
    required this.title,
    required this.linkLabel,
    required this.onLinkTap,
  });

  final String title;
  final String linkLabel;
  final VoidCallback onLinkTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.sectionTitle,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        TextButton(
          onPressed: onLinkTap,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.secondary,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            linkLabel,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
      ],
    );
  }
}

/// Page section title with optional action.
class SectionHeader extends StatelessWidget {

  const SectionHeader({

    super.key,

    required this.title,

    this.subtitle,

    this.action,

  });



  final String title;

  final String? subtitle;

  final Widget? action;



  @override

  Widget build(BuildContext context) {

    return Padding(

      padding: const EdgeInsets.only(bottom: AppSpacing.md),

      child: Row(

        crossAxisAlignment: CrossAxisAlignment.end,

        children: [

          Expanded(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(

                  title,

                  style: Theme.of(context).textTheme.titleLarge?.copyWith(

                        fontWeight: FontWeight.w700,

                        letterSpacing: -0.3,

                      ),

                ),

                if (subtitle != null) ...[

                  const SizedBox(height: 4),

                  Text(

                    subtitle!,

                    style: Theme.of(context).textTheme.bodyMedium,

                  ),

                ],

              ],

            ),

          ),

          if (action != null) action!,

        ],

      ),

    );

  }

}



/// In-page header below the app bar for admin screens.

class PageHeader extends StatelessWidget {

  const PageHeader({

    super.key,

    required this.title,

    this.subtitle,

    this.trailing,

  });



  final String title;

  final String? subtitle;

  final Widget? trailing;



  @override

  Widget build(BuildContext context) {

    return Padding(

      padding: const EdgeInsets.fromLTRB(

        AppSpacing.md,

        AppSpacing.sm,

        AppSpacing.md,

        AppSpacing.md,

      ),

      child: Row(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Expanded(

            child: Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                Text(

                  title,

                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(

                        fontWeight: FontWeight.w800,

                        letterSpacing: -0.5,

                      ),

                ),

                if (subtitle != null) ...[

                  const SizedBox(height: 4),

                  Text(

                    subtitle!,

                    style: Theme.of(context).textTheme.bodyMedium,

                  ),

                ],

              ],

            ),

          ),

          if (trailing != null) trailing!,

        ],

      ),

    );

  }

}



/// Soft gradient header used on auth and selection screens.

class BrandHeader extends StatelessWidget {

  const BrandHeader({

    super.key,

    required this.title,

    this.subtitle,

    this.compact = false,

  });



  final String title;

  final String? subtitle;

  final bool compact;



  @override

  Widget build(BuildContext context) {

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        compact ? AppSpacing.lg : AppSpacing.xxl,
        AppSpacing.lg,
        compact ? AppSpacing.xl : AppSpacing.xxl,
      ),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.cardLg),
        ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: -48,
            top: -56,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.heroAmber.withValues(alpha: 0.38),
                    AppColors.heroAmber.withValues(alpha: 0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.heroAmber,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.restaurant_menu_rounded,
                      color: Colors.black,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'OrderPlace',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? AppSpacing.lg : AppSpacing.xl),
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 26 : 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  height: 1.15,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 10),
                Text(
                  subtitle!,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

  }

}



/// Input field with consistent professional styling.

class AppTextField extends StatelessWidget {

  const AppTextField({

    super.key,

    required this.controller,

    required this.label,

    this.icon,

    this.obscureText = false,

    this.keyboardType,

    this.validator,

  });



  final TextEditingController controller;

  final String label;

  final IconData? icon;

  final bool obscureText;

  final TextInputType? keyboardType;

  final String? Function(String?)? validator;



  @override

  Widget build(BuildContext context) {

    return TextFormField(

      controller: controller,

      obscureText: obscureText,

      keyboardType: keyboardType,

      validator: validator,

      style: const TextStyle(fontWeight: FontWeight.w500),

      decoration: InputDecoration(

        labelText: label,

        prefixIcon: icon != null

            ? Icon(icon, size: 22, color: AppColors.textMuted)

            : null,

      ),

    );

  }

}



/// Inline banner for API / form errors.

class ErrorMessageBanner extends StatelessWidget {

  const ErrorMessageBanner({super.key, required this.message});



  final String message;



  @override

  Widget build(BuildContext context) {

    return Container(

      width: double.infinity,

      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.priority_high_rounded, color: Colors.white, size: 16),
          ),

          const SizedBox(width: 10),

          Expanded(

            child: Text(

              message,

              style: Theme.of(context).textTheme.bodyMedium?.copyWith(

                    color: AppColors.error,

                    fontWeight: FontWeight.w500,

                    height: 1.4,

                  ),

            ),

          ),

        ],

      ),

    );

  }

}



/// Consistent app bar with bottom divider for internal pages.

class AppPageBar extends StatelessWidget implements PreferredSizeWidget {

  const AppPageBar({

    super.key,

    required this.title,

    this.actions,

  });



  final String title;

  final List<Widget>? actions;



  @override

  Size get preferredSize => const Size.fromHeight(kToolbarHeight);



  @override

  Widget build(BuildContext context) {

    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(title),
      actions: actions,
    );

  }

}



/// Compact primary action for app bars.

class AppBarActionButton extends StatelessWidget {

  const AppBarActionButton({

    super.key,

    required this.label,

    required this.onPressed,

    this.icon = Icons.add_rounded,

  });



  final String label;

  final VoidCallback onPressed;

  final IconData icon;



  @override

  Widget build(BuildContext context) {

    return Padding(

      padding: const EdgeInsets.only(right: 8),

      child: DecoratedBox(

        decoration: BoxDecoration(

          gradient: const LinearGradient(colors: AppColors.primaryGradient),

          borderRadius: BorderRadius.circular(AppRadius.md),

          boxShadow: [

            BoxShadow(

              color: AppColors.primary.withValues(alpha: 0.2),

              blurRadius: 8,

              offset: const Offset(0, 3),

            ),

          ],

        ),

        child: Material(

          color: Colors.transparent,

          child: InkWell(

            onTap: onPressed,

            borderRadius: BorderRadius.circular(AppRadius.md),

            child: Padding(

              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),

              child: Row(

                mainAxisSize: MainAxisSize.min,

                children: [

                  Icon(icon, size: 18, color: Colors.white),

                  const SizedBox(width: 6),

                  Text(

                    label,

                    style: const TextStyle(

                      color: Colors.white,

                      fontWeight: FontWeight.w700,

                      fontSize: 13,

                    ),

                  ),

                ],

              ),

            ),

          ),

        ),

      ),

    );

  }

}



/// Welcome banner for dashboard-style pages.

class WelcomeBanner extends StatelessWidget {

  const WelcomeBanner({

    super.key,

    required this.title,

    required this.subtitle,

    this.icon = Icons.waving_hand_rounded,

  });



  final String title;

  final String subtitle;

  final IconData icon;



  @override

  Widget build(BuildContext context) {

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.darkCard,
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.heroAmber,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Colors.black, size: 26),
          ),
        ],
      ),
    );

  }

}


