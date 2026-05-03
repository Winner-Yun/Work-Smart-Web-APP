import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/app/routes/app_admin_route.dart';
import 'package:flutter_worksmart_mobile_app/config/language_manager.dart';
import 'package:flutter_worksmart_mobile_app/config/theme_manager.dart';

class AdminHeaderBar extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final bool isCompact;
  final String? profileImageUrl;
  final String displayName;
  const AdminHeaderBar(
    this.scaffoldKey, {
    this.isCompact = false,
    this.profileImageUrl,
    this.displayName = 'Admin',
    super.key,
  });

  @override
  State<AdminHeaderBar> createState() => _AdminHeaderBarState();
}

class _AdminHeaderBarState extends State<AdminHeaderBar> {
  bool _isProfileHovering = false;
  String? _profileImageUrl;
  String _displayName = 'Admin';
  StreamSubscription<User?>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileDocSub;

  @override
  Widget build(BuildContext context) {
    return _buildHeader(context, widget.isCompact);
  }

  @override
  void initState() {
    super.initState();
    _profileImageUrl = widget.profileImageUrl;
    _displayName = widget.displayName;

    LanguageManager().addListener(_onSettingsChanged);
    ThemeManager().addListener(_onSettingsChanged);

    _userSub = FirebaseAuth.instance.userChanges().listen((user) {
      if (user == null) {
        _profileDocSub?.cancel();
        setState(() {
          _profileImageUrl = widget.profileImageUrl;
          _displayName = widget.displayName;
        });
        return;
      }

      // apply firebase auth fields first
      setState(() {
        _profileImageUrl = user.photoURL ?? _profileImageUrl;
        _displayName =
            (user.displayName != null && user.displayName!.isNotEmpty)
            ? user.displayName!
            : _displayName;
      });

      // subscribe to admin_profiles document for live updates
      _profileDocSub?.cancel();
      _profileDocSub = FirebaseFirestore.instance
          .collection('admin_profiles')
          .doc(user.uid)
          .snapshots()
          .listen((doc) {
            if (!mounted) return;
            if (doc.exists && doc.data() != null) {
              final data = doc.data()!;
              setState(() {
                _profileImageUrl =
                    (data['profileImageUrl'] as String?) ?? _profileImageUrl;
                final name = (data['name'] as String?)?.trim();
                if (name != null && name.isNotEmpty) {
                  _displayName = name;
                }
              });
            }
          }, onError: (_) {});
    });
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Widget _buildHeader(BuildContext context, bool isCompact) {
    final surfaceColor = Theme.of(context).colorScheme.surface;
    final borderColor = Theme.of(context).dividerColor.withOpacity(0.6);
    final isDarkMode = ThemeManager().isDarkMode;

    return Container(
      height: 70,
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 16 : 24),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      child: Row(
        children: [
          if (isCompact)
            IconButton(
              onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          const Spacer(),
          _buildActionIcon(
            context: context,
            onTap: () => LanguageManager().changeLanguage(
              LanguageManager().locale == 'en' ? 'km' : 'en',
            ),
            child: Text(
              LanguageManager().locale.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          _buildActionIcon(
            context: context,
            onTap: () => ThemeManager().toggleTheme(!isDarkMode),
            child: Icon(
              isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              size: 20,
            ),
          ),
          const VerticalDivider(indent: 20, endIndent: 20),
          const SizedBox(width: 12),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                "Admin",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'HR Administrator',
                style: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          _buildHoverableProfile(context),
        ],
      ),
    );
  }

  Widget _buildHoverableProfile(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isProfileHovering = true),
      onExit: (_) => setState(() => _isProfileHovering = false),
      child: GestureDetector(
        onTap: () {
          Navigator.pushNamed(context, AppAdminRoute.systemSettings);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _isProfileHovering
                  ? Theme.of(context).colorScheme.primary
                  : Colors.transparent,
              width: 2,
            ),
          ),
          child: _buildProfileAvatar(context),
        ),
      ),
    );
  }

  Widget _buildProfileAvatar(BuildContext context) {
    final imageUrl = _profileImageUrl ?? widget.profileImageUrl;
    final initials = getInitials(_displayName);

    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          imageUrl,
          width: 36,
          height: 36,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return CircleAvatar(
              radius: 18,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          },
        ),
      );
    }

    return CircleAvatar(
      radius: 18,
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: Text(
        initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  void dispose() {
    LanguageManager().removeListener(_onSettingsChanged);
    ThemeManager().removeListener(_onSettingsChanged);
    _userSub?.cancel();
    _profileDocSub?.cancel();
    super.dispose();
  }

  Widget _buildActionIcon({
    required BuildContext context,
    required Widget child,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            hoverColor: Theme.of(context).colorScheme.primary.withOpacity(0.08),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).dividerColor.withOpacity(0.6),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  String getInitials(String name) {
    if (name.trim().isEmpty) return '';
    final parts = name.trim().split(RegExp(r"\s+"));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
