import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MinimalAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget title;
  final List<Widget>? actions;
  final Widget? leading; // thêm leading

  const MinimalAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading, // thêm vào constructor
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title is Text
          ? DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 30.0,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              child: title,
            )
          : title,
      centerTitle: true,
      backgroundColor: Colors.blue.shade600,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(12.0)),
      ),
      leading: leading, // dùng leading ở đây
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
