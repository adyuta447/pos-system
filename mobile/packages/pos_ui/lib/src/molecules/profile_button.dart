import 'package:material_ui/material_ui.dart';

import '../atoms/pos_avatar.dart';

class ProfileButton extends StatelessWidget {
  final PosAvatar avatar;
  final VoidCallback onTap;
  final bool selected;
  const ProfileButton({
    super.key,
    required this.avatar,
    required this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Pengaturan',
    child: Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: 3,
              color: selected ? Colors.white : Colors.transparent,
            ),
          ),
          child: avatar,
        ),
      ),
    ),
  );
}
