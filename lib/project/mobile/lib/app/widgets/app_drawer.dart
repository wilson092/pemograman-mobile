import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.cloud_outlined,
                      color: AppColors.accentBlueLight,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'WeatherInsight',
                    style: AppTextStyles.titleCard.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error),
              title: Text(
                'Keluar',
                style: AppTextStyles.bodyStrong.copyWith(color: AppColors.error),
              ),
              onTap: () async {
                try {
                  await GoogleSignIn().signOut();
                } catch (_) {
                  // Ignore signOut errors on platforms without Play Services.
                }
                ref.read(currentUserProvider.notifier).state = null;
                ref.read(authTokenProvider.notifier).state = null;
                ref.read(favoriteCitiesProvider.notifier).clear();
                if (context.mounted) {
                  Navigator.of(context).pop();
                  context.go('/login');
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
