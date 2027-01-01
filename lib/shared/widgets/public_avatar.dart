import 'package:sone_see_yar/shared/widgets/thumbnail_size.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../models/payload.dart';
import 'frost.dart';

class PublicAvatar extends StatelessWidget {
  const PublicAvatar(this.person, {super.key});
  final Fields? person;
  @override
  Widget build(BuildContext context) {
    final name = (person?['name'] as String?)?.trim() ?? '';
    final avatar = person?['avatar'];
    final image = avatar is String
        ? avatar
        : avatar is Fields
        ? (avatar['thumb'] ?? avatar['medium'] ?? avatar['large']) as String?
        : null;
    final fallback = Frost(
      radius: 14,
      child: Center(
        child: Text(
          name.isEmpty ? '—' : name.characters.first.toUpperCase(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: AppPalette.of(context).brand,
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox.square(
        dimension: 52,
        child: image == null || image.isEmpty
            ? fallback
            : CachedNetworkImage(
                memCacheWidth: thumbnailWidth(context, 52),
                imageUrl: image,
                fit: BoxFit.cover,

                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
