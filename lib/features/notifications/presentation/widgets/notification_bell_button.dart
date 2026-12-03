import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:w51/app/router/route_names.dart';
import 'package:w51/app/theme/app_colors.dart';
import 'package:w51/features/notifications/presentation/providers/notifications_provider.dart';

class NotificationBellButton extends ConsumerWidget {
  const NotificationBellButton({
    this.color = AppColors.primary,
    this.filledSurface = false,
    super.key,
  });

  final Color color;
  final bool filledSurface;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    final icon = Badge.count(
      count: unread,
      isLabelVisible: unread > 0,
      backgroundColor: AppColors.error,
      textColor: Colors.white,
      child: Icon(
        unread > 0
            ? Icons.notifications_active_outlined
            : Icons.notifications_none_rounded,
        color: color,
      ),
    );

    return IconButton(
      tooltip: unread > 0 ? 'Notifikasi ($unread belum dibaca)' : 'Notifikasi',
      style: filledSurface
          ? IconButton.styleFrom(
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.outline),
            )
          : null,
      onPressed: () => context.push(AppRoutes.notifications),
      icon: icon,
    );
  }
}
