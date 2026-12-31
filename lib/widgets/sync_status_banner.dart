import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

/// Restrained, calm sync status indicator shown only when relevant
/// (offline, pending sync, synchronising, or sync error).
class SyncStatusBanner extends StatelessWidget {
  final AppState appState;
  final bool compact;

  const SyncStatusBanner({
    super.key,
    required this.appState,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final status = appState.syncStatus;
    final pending = appState.pendingSyncCount;

    if (status == SyncStatus.online && pending == 0) {
      return const SizedBox.shrink();
    }

    IconData icon;
    Color accent;
    Color bg;
    String message;
    bool canRetry = false;

    switch (status) {
      case SyncStatus.synchronising:
        icon = Icons.sync;
        accent = AppColors.amber;
        bg = AppColors.amberSoft;
        message = 'Synchronising progress…';
        break;
      case SyncStatus.syncFailed:
        icon = Icons.cloud_off_outlined;
        accent = AppColors.crimson;
        bg = AppColors.crimsonSoft;
        message = pending > 0
            ? 'Sync paused ($pending saved locally)'
            : 'Sync paused — local progress is safe';
        canRetry = appState.isOnline && appState.isBackendConfigured;
        break;
      case SyncStatus.offline:
        icon = Icons.wifi_off_outlined;
        accent = AppColors.muted;
        bg = AppColors.surfaceSubtle;
        message = pending > 0
            ? 'Offline mode · $pending result${pending == 1 ? '' : 's'} queued'
            : 'Offline mode · All studies & quizzes available';
        break;
      case SyncStatus.backendUnavailable:
        icon = Icons.offline_pin_outlined;
        accent = AppColors.muted;
        bg = AppColors.surfaceSubtle;
        message = 'Studying locally · All studies & quizzes ready offline';
        break;
      case SyncStatus.online:
        icon = Icons.cloud_upload_outlined;
        accent = AppColors.amber;
        bg = AppColors.amberSoft;
        message = '$pending local result${pending == 1 ? '' : 's'} ready to sync';
        canRetry = true;
        break;
      case SyncStatus.localContentAvailable:
      case SyncStatus.localContentMissing:
        return const SizedBox.shrink();
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
          if (canRetry)
            TextButton(
              onPressed: () => appState.syncNow(),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 36),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Sync'),
            ),
        ],
      ),
    );
  }
}
