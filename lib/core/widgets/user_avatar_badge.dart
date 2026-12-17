import 'package:flutter/material.dart';
import 'package:ukkmate/core/services/backend_config.dart';

/// Displays the signed-in user's avatar, falling back to a gender-aware default asset.
class UserAvatarBadge extends StatefulWidget {
  final double radius;

  const UserAvatarBadge({super.key, this.radius = 18});

  @override
  State<UserAvatarBadge> createState() => _UserAvatarBadgeState();
}

class _UserAvatarBadgeState extends State<UserAvatarBadge> {
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await BackendConfig().getCurrentProfile();
      if (!mounted) return;
      setState(() => _profile = profile);
    } catch (_) {
      // Keep default avatar in unauthenticated/offline test environments.
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarUrl = _profile?['avatar_url'] as String?;
    final ImageProvider<Object> image = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? NetworkImage(avatarUrl)
        : AssetImage(
            BackendConfig.defaultAvatarAsset(
              _profile?['jenis_kelamin'] as String?,
            ),
          );
    return CircleAvatar(radius: widget.radius, backgroundImage: image);
  }
}
