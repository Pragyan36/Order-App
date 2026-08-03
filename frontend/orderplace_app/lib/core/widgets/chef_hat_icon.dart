import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _chefHatSvg = '''
<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M5.5 14.25C5.5 14.25 4 10.75 4 8.75C4 5.58 7.13 3.25 12 3.25C16.87 3.25 20 5.58 20 8.75C20 10.75 18.5 14.25 18.5 14.25" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M4.75 14.25H19.25C19.94 14.25 20.5 14.81 20.5 15.5V17.25C20.5 17.94 19.94 18.5 19.25 18.5H4.75C4.06 18.5 3.5 17.94 3.5 17.25V15.5C3.5 14.81 4.06 14.25 4.75 14.25Z" stroke="currentColor" stroke-width="1.75" stroke-linejoin="round"/>
  <path d="M7.25 18.5V20.25" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"/>
  <path d="M16.75 18.5V20.25" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"/>
</svg>
''';

/// Black outline chef hat icon for dashboard welcome card.
class ChefHatIcon extends StatelessWidget {
  const ChefHatIcon({
    super.key,
    this.size = 28,
    this.color = Colors.black,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _chefHatSvg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
