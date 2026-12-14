// The member's own profile photo: a private `member-photos` bucket keyed
// <org_id>/<member_id>/<millis>.jpg, pointed at by `members.photo_path`
// through the `set_my_photo` RPC (members have no write policy on tables).
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:logfitness_membership_flutter/data/member/current_member.dart';
import 'package:logfitness_membership_flutter/data/member/member_repository.dart';
import 'package:logfitness_membership_flutter/data/repository_guard.dart';
import 'package:logfitness_membership_flutter/domain/errors/app_failure.dart';
import 'package:logfitness_membership_flutter/supabase/supabase_providers.dart';

const String _bucket = 'member-photos';
const int _maxSide = 1024;

/// Re-encodes whatever the picker returned as a JPEG with no EXIF.
///
/// The picker alone is not enough: it keeps PNG as PNG, and on Android it
/// copies EXIF (GPS included) onto the resized file.
Uint8List toUploadJpeg(Uint8List bytes) {
  img.Image? image;
  try {
    image = img.decodeImage(bytes);
  } catch (_) {
    // Truncated or foreign data; reported below.
  }
  if (image == null) {
    throw const AppFailure(FailureKind.invalid, 'That file is not a photo.');
  }
  image = img.bakeOrientation(image);
  if (image.width > _maxSide || image.height > _maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: _maxSide)
        : img.copyResize(image, height: _maxSide);
  }
  if (image.hasAlpha) {
    // JPEG has no transparency; without a backdrop it turns black.
    final img.Image white = img.Image(width: image.width, height: image.height)
      ..clear(img.ColorRgb8(255, 255, 255));
    image = img.compositeImage(white, image);
  }
  image.exif = img.ExifData();
  return img.encodeJpg(image, quality: 85);
}

/// The Supabase calls, split out so the upload order can be tested.
class MemberPhotoStore {
  const MemberPhotoStore(this._client);

  final SupabaseClient _client;

  /// Picks the caller's row; RLS is what restricts it.
  Future<String?> photoPath(String memberId) async {
    final Map<String, dynamic>? row = await _client
        .from('members')
        .select('photo_path')
        .eq('id', memberId)
        .maybeSingle();
    return row?['photo_path'] as String?;
  }

  Future<String> signedUrl(String path) =>
      _client.storage.from(_bucket).createSignedUrl(path, 60 * 60 * 24);

  Future<void> upload(String path, Uint8List jpeg) => _client.storage
      .from(_bucket)
      .uploadBinary(
        path,
        jpeg,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );

  Future<void> remove(String path) =>
      _client.storage.from(_bucket).remove(<String>[path]);

  /// Returns the path the record pointed at before, if any.
  Future<String?> setMyPhoto(String path) async =>
      await _client.rpc(
            'set_my_photo',
            params: <String, dynamic>{'p_path': path},
          )
          as String?;
}

class MemberPhotoRepository {
  const MemberPhotoRepository(this._store);

  final MemberPhotoStore _store;

  /// A signed URL for the member's photo, or null when they have none.
  Future<String?> photoUrl(CurrentMember me) => guardFailures(() async {
    final String? path = await _store.photoPath(me.memberId);
    return path == null ? null : _store.signedUrl(path);
  });

  Future<void> setPhoto(CurrentMember me, Uint8List picked) =>
      guardFailures(() async {
        final Uint8List jpeg = await compute(toUploadJpeg, picked);
        final String path =
            '${me.orgId}/${me.memberId}/'
            '${DateTime.now().millisecondsSinceEpoch}.jpg';
        await _store.upload(path, jpeg);
        final String? previous;
        try {
          previous = await _store.setMyPhoto(path);
        } catch (_) {
          await _removeQuietly(path);
          rethrow;
        }
        if (previous != null && previous != path) {
          await _removeQuietly(previous);
        }
      });

  /// A leftover object is not worth failing the member's change over.
  Future<void> _removeQuietly(String path) async {
    try {
      await _store.remove(path);
    } catch (e) {
      debugPrint('Photo cleanup failed: ${e.runtimeType}');
    }
  }
}

final memberPhotoRepositoryProvider = Provider<MemberPhotoRepository>((ref) {
  return MemberPhotoRepository(
    MemberPhotoStore(ref.watch(supabaseClientProvider)),
  );
});

/// Null (initials) when there is no photo. A failure reads the same way.
final memberPhotoUrlProvider = FutureProvider.autoDispose<String?>((ref) async {
  final CurrentMember me = await ref.watch(memberSelfProvider.future);
  return ref.watch(memberPhotoRepositoryProvider).photoUrl(me);
});
