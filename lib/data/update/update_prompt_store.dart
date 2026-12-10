import 'package:shared_preferences/shared_preferences.dart';

/// `shared_preferences` key: `release|date` of the last dialog.
const String kUpdatePromptedKey = 'update_prompted';

/// Whether the "Update available" dialog may be shown now for [releaseId], and
/// if so records that it was: at most once per calendar day per version. False
/// when preferences cannot be read or written, so a broken store can never
/// make the dialog repeat.
Future<bool> claimUpdatePrompt(String releaseId, DateTime now) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String stamp = '$releaseId|${now.year}-${now.month}-${now.day}';
    if (prefs.getString(kUpdatePromptedKey) == stamp) {
      return false;
    }
    return await prefs.setString(kUpdatePromptedKey, stamp);
  } catch (_) {
    return false;
  }
}
