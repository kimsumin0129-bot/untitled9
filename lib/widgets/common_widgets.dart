import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../utils/format.dart';

// 여러 화면에서 같이 쓰는 파스텔 박스·버튼 위젯

/// 둥근 파스텔 상자
class SoftBox extends StatelessWidget {
  final Color color;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  const SoftBox({
    super.key,
    required this.color,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = 28,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// 동그란 아이콘 버튼
class CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final double size;
  final bool outlined;

  const CircleBtn({
    super.key,
    required this.icon,
    this.onTap,
    this.bg = Colors.white,
    this.fg = kInk,
    this.size = 44,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: CircleBorder(
        side: outlined
            ? const BorderSide(color: Colors.black12)
            : BorderSide.none,
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.45, color: fg),
        ),
      ),
    );
  }
}

/// 작은 알약 모양 태그
class Pill extends StatelessWidget {
  final String text;
  final Color bg;
  const Pill(this.text, {super.key, this.bg = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// 상자 맨 위 줄: [동그란 아이콘] 제목 ............ ···
Widget boxHeader(IconData icon, String title) => Row(
  children: [
    CircleBtn(icon: icon, size: 38),
    const SizedBox(width: 10),
    Text(title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
    const Spacer(),
    const Icon(Icons.more_horiz, color: Colors.black45),
  ],
);

/// 큰 숫자 + 작은 "원"
Widget bigWon(int v, {double size = 40}) => Row(
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
    Text(won(v).replaceAll('원', ''),
        style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            height: 1,
            color: kInk)),
    const Padding(
      padding: EdgeInsets.only(left: 4, bottom: 4),
      child: Text('원',
          style: TextStyle(fontSize: 14, color: Colors.black54)),
    ),
  ],
);
