// The tappable avatar at the top of Profile.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/member/current_member.dart';
import 'package:logfitness_membership_flutter/data/member/member_photo_repository.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/features/profile/photo_crop.dart';
import 'package:logfitness_membership_flutter/features/profile/photo_picker.dart';
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key profileAvatarKey = Key('profile-avatar');
const Key profilePhotoCameraKey = Key('profile-photo-camera');
const Key profilePhotoLibraryKey = Key('profile-photo-library');

/// True while an upload is in flight. Lives outside the widget so leaving the
/// screen cannot start a second one.
class PhotoUploadController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> upload(CurrentMember me, Uint8List bytes) async {
    if (state) {
      return;
    }
    state = true;
    try {
      await ref.read(memberPhotoRepositoryProvider).setPhoto(me, bytes);
      ref.invalidate(memberPhotoUrlProvider);
    } finally {
      state = false;
    }
  }
}

final photoUploadProvider = NotifierProvider<PhotoUploadController, bool>(
  PhotoUploadController.new,
);

class ProfileAvatar extends ConsumerStatefulWidget {
  const ProfileAvatar({
    required this.member,
    required this.initials,
    super.key,
  });

  final CurrentMember member;
  final String initials;

  @override
  ConsumerState<ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends ConsumerState<ProfileAvatar> {
  static const double _size = 88;

  /// The sheet or the system picker is open.
  bool _choosing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _recoverLost());
  }

  Future<void> _recoverLost() async {
    if (!mounted) {
      return;
    }
    try {
      final Uint8List? bytes = await ref.read(photoPickerProvider).lost();
      if (bytes != null && mounted) {
        await _adjustAndUpload(bytes);
      }
    } catch (e) {
      debugPrint('Lost photo not recovered: ${e.runtimeType}');
    }
  }

  Future<void> _change() async {
    if (_choosing || ref.read(photoUploadProvider)) {
      return;
    }
    _choosing = true;
    try {
      final ImageSource? source = await _chooseSource();
      if (source == null || !mounted) {
        return;
      }
      final Uint8List? bytes;
      try {
        bytes = await ref.read(photoPickerProvider).pick(source);
      } on PlatformException catch (e) {
        if (mounted) {
          await _showPickError(e);
        }
        return;
      }
      if (bytes != null && mounted) {
        await _adjustAndUpload(bytes);
      }
    } finally {
      _choosing = false;
    }
  }

  Future<ImageSource?> _chooseSource() {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return showModalBottomSheet<ImageSource>(
      context: context,
      useRootNavigator: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              key: profilePhotoCameraKey,
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(l10n.profilePhotoTake),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              key: profilePhotoLibraryKey,
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.profilePhotoLibrary),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _adjustAndUpload(Uint8List picked) async {
    final Uint8List? cut = await ref.read(photoCropperProvider)(
      context,
      picked,
    );
    if (cut != null && mounted) {
      await _upload(cut);
    }
  }

  Future<void> _upload(Uint8List bytes) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    String message = l10n.profilePhotoSaved;
    try {
      await ref.read(photoUploadProvider.notifier).upload(widget.member, bytes);
    } catch (e, st) {
      message = mapError(e, st).kind == FailureKind.offline
          ? l10n.profilePhotoOffline
          : l10n.profilePhotoFailed;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showPickError(PlatformException error) async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? denied = switch (error.code) {
      'camera_access_denied' ||
      'camera_access_restricted' => l10n.profilePhotoCameraDenied,
      'photo_access_denied' ||
      'photo_access_restricted' => l10n.profilePhotoLibraryDenied,
      _ => null,
    };
    if (denied == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.profilePhotoPickFailed)));
      return;
    }
    final bool? open = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        content: Text(denied),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.checkinOpenSettings),
          ),
        ],
      ),
    );
    if (open == true && mounted) {
      await ref.read(photoPickerProvider).openSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool busy = ref.watch(photoUploadProvider);
    final String? url = ref.watch(memberPhotoUrlProvider).value;

    final Widget initials = Center(
      child: Text(
        widget.initials,
        style: theme.textTheme.headlineSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: !busy,
      label: busy ? l10n.profilePhotoUploading : l10n.profilePhotoChange,
      excludeSemantics: true,
      onTap: busy ? null : _change,
      child: InkWell(
        key: profileAvatarKey,
        customBorder: const CircleBorder(),
        onTap: busy ? null : _change,
        child: SizedBox.square(
          dimension: _size,
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: ClipOval(
                  child: ColoredBox(
                    color: scheme.primary,
                    child: url == null
                        ? initials
                        : Image.network(
                            url,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => initials,
                          ),
                  ),
                ),
              ),
              if (busy)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(Brand.spaceLg),
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: scheme.secondaryContainer,
                  child: Icon(
                    Icons.photo_camera,
                    size: 16,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
