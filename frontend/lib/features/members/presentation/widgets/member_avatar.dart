import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/member_model.dart';
import '../providers/member_providers.dart';

/// Avatar réutilisable d'un fidèle.
///
/// Affiche la photo privée authentifiée lorsque `member.hasPhoto == true`
/// (mise en cache via [memberPhotoProvider]) et se replie sur les initiales
/// en l'absence de photo ou en cas d'erreur de chargement.
class MemberAvatar extends ConsumerWidget {
  const MemberAvatar({
    super.key,
    required this.member,
    this.size = 44,
    this.borderRadius = 14,
    this.initialsStyle,
  });

  final MemberModel member;
  final double size;
  final double borderRadius;
  final TextStyle? initialsStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bg = member.isArchived ? AppColors.infoBgSubtle : AppColors.primary;
    final fg =
        member.isArchived ? AppColors.info : AppColors.textOnDarkPrimary;
    final textTheme = Theme.of(context).textTheme;
    final effectiveStyle = (initialsStyle ?? textTheme.titleSmall)?.copyWith(
      color: fg,
      fontWeight: FontWeight.w700,
    );
    final initials = _initials(member.fullName);

    Widget fallbackBox() {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Text(initials, style: effectiveStyle),
      );
    }

    if (!member.hasPhoto) {
      return fallbackBox();
    }

    final asyncPhoto = ref.watch(memberPhotoProvider(member.id));

    return asyncPhoto.when(
      loading: () => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: SizedBox(
          width: size * 0.4,
          height: size * 0.4,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: fg,
          ),
        ),
      ),
      error: (_, _) => fallbackBox(),
      data: (bytes) => ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => fallbackBox(),
        ),
      ),
    );
  }

  static String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

